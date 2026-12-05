local Net = PLib.Net

local Stream = { channels = {}, outgoing = {}, incoming = {}, counts = setmetatable({}, { __mode = "k" }) }
Net.StreamState = Stream

local CHUNK = 16000
local PUMP_INTERVAL = 0.1
local MAX_CONCURRENT = 2
local DEFAULT_TIMEOUT = 20
local NAME_PATTERN = "^[%a][%w_]*%.[%w_%.]+$"

Stream.CHUNK = CHUNK

local FIELDS = {
    { "sid", "u16" },
    { "channel", "str", { max = 64, pattern = NAME_PATTERN } },
    { "index", "u16" },
    { "count", "u16" },
    { "total", "u32" },
    { "chunk", "data", CHUNK },
}

Net.Register("p_lib.stream.down", { dir = "toClient", fields = FIELDS })
Net.Register("p_lib.stream.up", { dir = "toServer", fields = FIELDS, rate = { 48, 32 } })

function Net.RegisterStream(name, def)
    assert(type(name) == "string" and string.find(name, NAME_PATTERN), "Net.RegisterStream: invalid name " .. tostring(name))
    assert(def.dir == "toServer" or def.dir == "toClient", "Net.RegisterStream: dir must be toServer or toClient")
    assert(type(def.maxBytes) == "number" and def.maxBytes > 0 and def.maxBytes <= 64 * 1024 * 1024, "Net.RegisterStream: maxBytes required")
    local previous = Stream.channels[name]
    local rate = def.rate or (def.dir == "toServer" and { 2, 0.2 })
    Stream.channels[name] = {
        name = name,
        dir = def.dir,
        maxBytes = def.maxBytes,
        privilege = def.privilege,
        json = def.json == true,
        timeout = def.timeout or DEFAULT_TIMEOUT,
        limiter = rate and PLib.RateLimit.New(rate[1], rate[2]),
        handler = previous and previous.handler,
    }
end

function Net.ReceiveStream(name, fn)
    local channel = Stream.channels[name]
    assert(channel, "Net.ReceiveStream: unknown stream " .. tostring(name))
    channel.handler = fn
end

local function pack(payload)
    if #payload > 64 then
        local compressed = util.Compress(payload)
        if compressed and #compressed + 1 < #payload then return "Z" .. compressed end
    end
    return "R" .. payload
end

local function unpackBlob(blob, maxBytes)
    local mode, body = string.sub(blob, 1, 1), string.sub(blob, 2)
    if mode == "R" then
        if #body > maxBytes then return nil end
        return body
    end
    if mode == "Z" then
        local out = util.Decompress(body, maxBytes)
        if not out or #out > maxBytes then return nil end
        return out
    end
end

local nextSid = 0

local function chunksPerPump()
    local Config = PLib.Config
    local perSecond = Config and Config.Get("p_lib.streamChunksPerSecond") or 8
    return math.max(1, math.ceil(perSecond * PUMP_INTERVAL))
end

local function pump()
    local budget = chunksPerPump()
    local remaining = {}
    for _, job in ipairs(Stream.outgoing) do
        local done = false
        for _ = 1, budget do
            local index = job.next
            local first = (index - 1) * CHUNK + 1
            local data = {
                sid = job.sid,
                channel = job.channel,
                index = index,
                count = job.count,
                total = #job.blob,
                chunk = string.sub(job.blob, first, first + CHUNK - 1),
            }
            if SERVER then
                local targets = {}
                for _, ply in ipairs(job.recipients) do
                    if IsValid(ply) then targets[#targets + 1] = ply end
                end
                if #targets == 0 then
                    done = true
                    break
                end
                Net.Send("p_lib.stream.down", data, targets)
            else
                Net.SendToServer("p_lib.stream.up", data)
            end
            job.next = index + 1
            if job.next > job.count then
                done = true
                break
            end
        end
        if done then
            if job.onDone then PLib.Util.Protect("stream callback " .. job.channel, job.onDone) end
        else
            remaining[#remaining + 1] = job
        end
    end
    Stream.outgoing = remaining
    if #remaining == 0 then timer.Remove("PLib.Stream.Pump") end
end

local function enqueue(name, payload, recipients, onDone)
    local channel = Stream.channels[name]
    assert(channel, "Net.Stream: unknown stream " .. tostring(name))
    if type(payload) == "table" then payload = util.TableToJSON(payload) end
    assert(type(payload) == "string", "Net.Stream: payload must be a string or a table")
    assert(#payload <= channel.maxBytes, "Net.Stream: payload larger than " .. channel.maxBytes .. " bytes")
    local blob = pack(payload)
    nextSid = nextSid % 65535 + 1
    local job = {
        sid = nextSid,
        channel = name,
        blob = blob,
        count = math.max(1, math.ceil(#blob / CHUNK)),
        next = 1,
        recipients = recipients,
        onDone = onDone,
    }
    Stream.outgoing[#Stream.outgoing + 1] = job
    if not timer.Exists("PLib.Stream.Pump") then timer.Create("PLib.Stream.Pump", PUMP_INTERVAL, 0, pump) end
    return job.sid
end

function Net.Stream(name, payload, recipients, onDone)
    assert(SERVER, "Net.Stream is server-side")
    assert(Stream.channels[name] and Stream.channels[name].dir == "toClient", "Net.Stream: " .. tostring(name) .. " is not a toClient stream")
    if recipients == nil then
        recipients = player.GetHumans and player.GetHumans() or player.GetAll()
    elseif type(recipients) ~= "table" or recipients.IsPlayer then
        recipients = { recipients }
    end
    return enqueue(name, payload, recipients, onDone)
end

function Net.StreamToServer(name, payload, onDone)
    assert(CLIENT, "Net.StreamToServer is client-side")
    assert(Stream.channels[name] and Stream.channels[name].dir == "toServer", "Net.StreamToServer: " .. tostring(name) .. " is not a toServer stream")
    return enqueue(name, payload, nil, onDone)
end

local function reject(ply, key, reason)
    if key then
        local state = Stream.incoming[key]
        if state and SERVER and IsValid(ply) then Stream.counts[ply] = math.max(0, (Stream.counts[ply] or 1) - 1) end
        Stream.incoming[key] = nil
    end
    if SERVER and IsValid(ply) then Net.abuse[ply] = (Net.abuse[ply] or 0) + 1 end
    PLib.Log.Debug("stream chunk rejected from %s: %s", tostring(ply), reason)
    PLib.Util.RunHook("PLib.Net.OnRejected", ply, "p_lib.stream", reason)
end

local function finish(ply, key, state)
    Stream.incoming[key] = nil
    if SERVER and IsValid(ply) then Stream.counts[ply] = math.max(0, (Stream.counts[ply] or 1) - 1) end
    local channel = state.channel
    local payload = unpackBlob(table.concat(state.parts), channel.maxBytes)
    if not payload then return reject(ply, nil, "payload too large or corrupt") end
    if channel.json then
        local data, err = PLib.Serialize.DecodeJSON(payload, { maxBytes = channel.maxBytes })
        if not data then return reject(ply, nil, "json: " .. tostring(err)) end
        payload = data
    end
    if not channel.handler then return end
    local ok, err
    if SERVER then
        ok, err = xpcall(channel.handler, debug.traceback, ply, payload)
    else
        ok, err = xpcall(channel.handler, debug.traceback, payload)
    end
    if not ok then PLib.Log.Error("stream handler for %s failed: %s", channel.name, err) end
end

local function onChunk(ply, data, expectedDir)
    local channel = Stream.channels[data.channel]
    local key = (SERVER and tostring(ply:UserID()) or "server") .. ":" .. data.sid
    if not channel or channel.dir ~= expectedDir then return reject(ply, nil, "unknown channel") end
    local state = Stream.incoming[key]
    if data.index == 1 then
        if state then reject(ply, key, "restarted stream") end
        if data.total > channel.maxBytes + 1024 or data.total < 1 then return reject(ply, nil, "too large") end
        if data.count ~= math.max(1, math.ceil(data.total / CHUNK)) then return reject(ply, nil, "bad chunk count") end
        if SERVER then
            if channel.privilege and not PLib.Perm.Has(ply, channel.privilege) then return reject(ply, nil, "denied") end
            if channel.limiter and not channel.limiter:Take(ply) then return reject(ply, nil, "rate") end
            if (Stream.counts[ply] or 0) >= MAX_CONCURRENT then return reject(ply, nil, "too many streams") end
            Stream.counts[ply] = (Stream.counts[ply] or 0) + 1
        end
        state = { channel = channel, count = data.count, total = data.total, parts = {}, received = 0, at = SysTime() }
        Stream.incoming[key] = state
    elseif not state then
        return reject(ply, nil, "unknown stream")
    end
    if state.channel ~= channel or state.count ~= data.count or state.total ~= data.total then return reject(ply, key, "inconsistent") end
    if data.index ~= state.received + 1 then return reject(ply, key, "out of order") end
    local expected = data.index < data.count and CHUNK or (data.total - (data.count - 1) * CHUNK)
    if #data.chunk ~= expected then return reject(ply, key, "bad chunk size") end
    state.received = data.index
    state.parts[data.index] = data.chunk
    state.at = SysTime()
    if state.received == state.count then finish(ply, key, state) end
end

if SERVER then
    Net.Receive("p_lib.stream.up", function(ply, data) onChunk(ply, data, "toServer") end)

    hook.Add("PlayerDisconnected", "PLib.Stream", function(ply)
        local prefix = tostring(ply:UserID()) .. ":"
        for key in pairs(Stream.incoming) do
            if string.sub(key, 1, #prefix) == prefix then Stream.incoming[key] = nil end
        end
        Stream.counts[ply] = nil
    end)
else
    Net.Receive("p_lib.stream.down", function(data) onChunk(nil, data, "toClient") end)
end

timer.Create("PLib.Stream.Expire", 5, 0, function()
    local now = SysTime()
    for key, state in pairs(Stream.incoming) do
        if now - state.at > state.channel.timeout then
            Stream.incoming[key] = nil
            if SERVER then
                local id = tonumber(string.match(key, "^(%d+):"))
                local ply = id and Player(id)
                if IsValid(ply) then Stream.counts[ply] = math.max(0, (Stream.counts[ply] or 1) - 1) end
            end
        end
    end
end)
