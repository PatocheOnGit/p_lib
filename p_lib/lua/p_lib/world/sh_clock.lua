local Clock = { offset = 0, rtt = nil, countdowns = {}, daily = {}, synced = false }
PLib.Clock = Clock

local Net, Util = PLib.Net, PLib.Util

Net.RegisterRequest("p_lib.clock", { rate = { 4, 0.5 }, reply = { { "now", "double" } } })
Net.Register("p_lib.countdown", {
    dir = "toClient",
    fields = { { "id", "str", { max = 64, pattern = "^[%w_%.%-]+$" } }, { "endsAt", "double" }, { "ns", "str", 32 }, { "label", "str", 96 } },
})

function Clock.ParseHHMM(text)
    local h, m = string.match(text or "", "^(%d%d?):(%d%d)$")
    h, m = tonumber(h), tonumber(m)
    if not h or h > 23 or m > 59 then return nil end
    return h, m
end

function Clock.NextDaily(hhmm, now)
    local h, m = Clock.ParseHHMM(hhmm)
    assert(h, "Clock: time must be HH:MM")
    now = now or os.time()
    local t = os.date("*t", now)
    t.hour, t.min, t.sec = h, m, 0
    local at = os.time(t)
    if at <= now then
        t.day = t.day + 1
        at = os.time(t)
    end
    return at
end

if SERVER then
    function Clock.ServerTime() return os.time() end

    Net.Answer("p_lib.clock", function()
        return true, { now = os.time() }
    end)

    function Clock.StartCountdown(id, seconds, recipients, ns, label)
        local endsAt = CurTime() + seconds
        Clock.countdowns[id] = { endsAt = endsAt, ns = ns or "p_lib", label = label or "" }
        Net.Send("p_lib.countdown", { id = id, endsAt = endsAt, ns = ns or "p_lib", label = label or "" }, recipients or PLib.Sync.ReadyPlayers())
    end

    function Clock.StopCountdown(id, recipients)
        Clock.countdowns[id] = nil
        Net.Send("p_lib.countdown", { id = id, endsAt = 0, ns = "p_lib", label = "" }, recipients or PLib.Sync.ReadyPlayers())
    end

    hook.Add("PLib.PlayerReady", "PLib.Clock", function(ply)
        local now = CurTime()
        for id, cd in pairs(Clock.countdowns) do
            if cd.endsAt > now then Net.Send("p_lib.countdown", { id = id, endsAt = cd.endsAt, ns = cd.ns, label = cd.label }, ply) end
        end
    end)

    function Clock.Daily(id, hhmm, fn)
        Clock.daily[id] = { at = Clock.NextDaily(hhmm), hhmm = hhmm, fn = fn }
        if not timer.Exists("PLib.Clock.Daily") then timer.Create("PLib.Clock.Daily", 10, 0, Clock.CheckDaily) end
    end

    function Clock.CancelDaily(id)
        Clock.daily[id] = nil
    end

    function Clock.CheckDaily(now)
        now = now or os.time()
        for id, entry in pairs(Clock.daily) do
            if now >= entry.at then
                entry.at = Clock.NextDaily(entry.hhmm, now + 60)
                Util.Protect("daily task " .. tostring(id), entry.fn)
            end
        end
    end
else
    function Clock.ServerTime()
        return os.time() + Clock.offset
    end

    function Clock.Sync(samples)
        samples = samples or 3
        local best
        local function sample(i)
            if i > samples then
                if best then
                    Clock.offset, Clock.rtt, Clock.synced = best.offset, best.rtt, true
                    Util.RunHook("PLib.Clock.OnSynced", best.offset, best.rtt)
                end
                return
            end
            local sent = SysTime()
            Net.Request("p_lib.clock", {}, function(ok, data)
                if ok then
                    local rtt = SysTime() - sent
                    local offset = data.now - os.time()
                    if not best or rtt < best.rtt then best = { offset = offset, rtt = rtt } end
                end
                timer.Simple(0.5, function() sample(i + 1) end)
            end, 5)
        end
        sample(1)
    end

    hook.Add("InitPostEntity", "PLib.Clock", function() timer.Simple(2, function() Clock.Sync() end) end)

    Net.Receive("p_lib.countdown", function(data)
        if data.endsAt <= 0 then
            Clock.countdowns[data.id] = nil
        else
            Clock.countdowns[data.id] = { endsAt = data.endsAt, ns = data.ns, label = data.label }
        end
        Util.RunHook("PLib.Clock.OnCountdown", data.id, Clock.countdowns[data.id])
    end)
end

function Clock.Remaining(id)
    local cd = Clock.countdowns[id]
    if not cd then return nil end
    return math.max(0, cd.endsAt - CurTime())
end
