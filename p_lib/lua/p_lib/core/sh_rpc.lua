local Net = PLib.Net

local requests = {}
local pending = {}
local nextId = 0
local DEFAULT_TIMEOUT = 10
local DEFAULT_RATE = { 5, 1 }

function Net.RegisterRequest(name, def)
    local fields = { { "_rid", "u16" } }
    for _, spec in ipairs(def.fields or {}) do fields[#fields + 1] = spec end
    local replyFields = { { "_rid", "u16" } }
    for _, spec in ipairs(def.reply or {}) do replyFields[#replyFields + 1] = spec end
    -- the net limit is twice the request's own so a flooding client gets "rate" a few times, then nothing
    local rate = def.rate or DEFAULT_RATE
    Net.Register(name, { dir = "toServer", fields = fields, rate = { rate[1] * 2, rate[2] * 2 } })
    Net.Register(name .. ".reply", { dir = "toClient", fields = replyFields })
    -- Refusals have their own message: the reply fields of a refused request do not exist.
    Net.Register(name .. ".fail", { dir = "toClient", fields = { { "_rid", "u16" }, { "_err", "str", 64 } } })
    local previous = requests[name]
    requests[name] = {
        name = name,
        timeout = def.timeout or DEFAULT_TIMEOUT,
        privilege = def.privilege,
        limiter = PLib.RateLimit.New(rate[1], rate[2]),
        answer = previous and previous.answer,
    }
    if SERVER then
        local function fail(ply, rid, err)
            Net.Send(name .. ".fail", { _rid = rid, _err = PLib.Util.Utf8Truncate(tostring(err or "refused"), 64) }, ply)
        end
        Net.Receive(name, function(ply, data)
            local request = requests[name]
            local rid = data._rid
            data._rid = nil
            if not request.limiter:Take(ply) then
                Net.abuse[ply] = (Net.abuse[ply] or 0) + 1
                return fail(ply, rid, "rate")
            end
            if request.privilege and not PLib.Perm.Has(ply, request.privilege) then
                Net.abuse[ply] = (Net.abuse[ply] or 0) + 1
                return fail(ply, rid, "denied")
            end
            if not request.answer then return fail(ply, rid, "no_handler") end
            local ok, success, result = xpcall(request.answer, debug.traceback, ply, data)
            if not ok then
                PLib.Log.Error("request %s failed: %s", name, tostring(success))
                return fail(ply, rid, "server_error")
            end
            if not success then return fail(ply, rid, result) end
            local reply = { _rid = rid }
            for k, v in pairs(result or {}) do reply[k] = v end
            local okSend, err = pcall(Net.Send, name .. ".reply", reply, ply)
            if not okSend then
                PLib.Log.Error("reply for %s could not be sent: %s", name, tostring(err))
                fail(ply, rid, "bad_reply")
            end
        end)
    else
        local function settle(rid, ok, payload)
            local entry = pending[rid]
            if not entry or entry.name ~= name then return end
            pending[rid] = nil
            timer.Remove("PLib.Request." .. rid)
            local success, failure = xpcall(entry.callback, debug.traceback, ok, payload)
            if not success then PLib.Log.Error("request callback for %s failed: %s", name, failure) end
        end
        Net.Receive(name .. ".reply", function(data)
            local rid = data._rid
            data._rid = nil
            settle(rid, true, data)
        end)
        Net.Receive(name .. ".fail", function(data)
            settle(data._rid, false, data._err)
        end)
    end
end

function Net.Answer(name, fn)
    assert(requests[name], "Net.Answer: unknown request " .. tostring(name))
    requests[name].answer = fn
end

function Net.Request(name, data, callback, timeout)
    assert(CLIENT, "Net.Request is client-side")
    local request = requests[name]
    assert(request, "Net.Request: unknown request " .. tostring(name))
    callback = callback or function() end
    for _ = 1, 65535 do
        nextId = nextId % 65535 + 1
        if not pending[nextId] then break end
    end
    local rid = nextId
    pending[rid] = { name = name, callback = callback }
    local payload = { _rid = rid }
    for k, v in pairs(data or {}) do payload[k] = v end
    Net.SendToServer(name, payload)
    timer.Create("PLib.Request." .. rid, timeout or request.timeout, 1, function()
        local entry = pending[rid]
        if not entry then return end
        pending[rid] = nil
        local ok, err = xpcall(entry.callback, debug.traceback, false, "timeout")
        if not ok then PLib.Log.Error("request callback for %s failed: %s", name, err) end
    end)
    return rid
end

function Net.RequestAsync(name, data, timeout)
    return PLib.Async.Promise(function(resolve, reject)
        Net.Request(name, data, function(ok, result)
            if ok then resolve(result) else reject(result) end
        end, timeout)
    end)
end

function Net.PendingRequests()
    local n = 0
    for _ in pairs(pending) do n = n + 1 end
    return n
end
