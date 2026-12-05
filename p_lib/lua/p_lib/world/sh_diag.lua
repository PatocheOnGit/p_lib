local Diag = { sent = 0 }
PLib.Diag = Diag

local Net, Util = PLib.Net, PLib.Util

PLib.Self.Config.Define("clientDiagnostics", { category = "security", type = "bool", default = false, replicated = true })
PLib.Perm.Register("p_lib.dev", "superadmin", "Run p_lib tests, benchmarks and profilers")

Net.Register("p_lib.diag", {
    dir = "toServer",
    rate = { 3, 0.05 },
    fields = { { "source", "str", 64 }, { "text", "str", { max = 600, raw = true } } },
})

function Diag.NetReport(limit)
    local rows = {}
    for name, msg in pairs(Net.messages) do
        if (msg.sentCount or 0) + (msg.receivedCount or 0) + (msg.rejected or 0) > 0 then
            rows[#rows + 1] = { name = name, sent = msg.sentCount or 0, sentBytes = msg.sentBytes or 0, received = msg.receivedCount or 0, receivedBytes = math.ceil((msg.receivedBits or 0) / 8), rejected = msg.rejected or 0 }
        end
    end
    table.sort(rows, function(a, b) return a.sentBytes + a.receivedBytes > b.sentBytes + b.receivedBytes end)
    local out = {}
    for i = 1, math.min(limit or 20, #rows) do out[i] = rows[i] end
    return out
end

function Diag.ProfileHooks(seconds, callback)
    local stats, wrapped = {}, {}
    for event, list in pairs(hook.GetTable()) do
        for id, fn in pairs(list) do
            if type(fn) == "function" then
                local key = event .. " / " .. tostring(id)
                local entry = { calls = 0, time = 0 }
                stats[key] = entry
                local wrapper
                if type(id) == "string" then
                    wrapper = function(...)
                        local started = SysTime()
                        local a, b, c, d = fn(...)
                        entry.time = entry.time + SysTime() - started
                        entry.calls = entry.calls + 1
                        return a, b, c, d
                    end
                else
                    wrapper = function(owner, ...)
                        local started = SysTime()
                        local a, b, c, d = fn(owner, ...)
                        entry.time = entry.time + SysTime() - started
                        entry.calls = entry.calls + 1
                        return a, b, c, d
                    end
                end
                wrapped[#wrapped + 1] = { event = event, id = id, original = fn, wrapper = wrapper }
                hook.Add(event, id, wrapper)
            end
        end
    end
    timer.Simple(seconds, function()
        for _, w in ipairs(wrapped) do
            local list = hook.GetTable()[w.event]
            if list and list[w.id] == w.wrapper then hook.Add(w.event, w.id, w.original) end
        end
        local rows = {}
        for key, entry in pairs(stats) do
            if entry.calls > 0 then rows[#rows + 1] = { hook = key, calls = entry.calls, ms = entry.time * 1000, perCallUs = entry.time / entry.calls * 1e6 } end
        end
        table.sort(rows, function(a, b) return a.ms > b.ms end)
        callback(rows)
    end)
end

PLib.Self.Commands.Add("profile", {
    realm = "shared",
    privilege = "@p_lib.dev",
    help = "commands.help.profile",
    args = { { "seconds", "int", min = 1, max = 60, optional = true, default = 5 } },
    run = function(ctx, args)
        ctx:Print("profiling hooks for " .. args.seconds .. " s (" .. (SERVER and "server" or "client") .. ")")
        Diag.ProfileHooks(args.seconds, function(rows)
            for i = 1, math.min(15, #rows) do
                local r = rows[i]
                ctx:Print(string.format("%8.2f ms %7d calls %8.1f us  %s", r.ms, r.calls, r.perCallUs, r.hook))
            end
        end)
    end,
})

PLib.Self.Commands.Add("netstats", {
    privilege = "@p_lib.dev",
    help = "commands.help.netstats",
    run = function(ctx)
        for _, r in ipairs(Diag.NetReport(25)) do
            ctx:Print(string.format("%-36s sent %6d (%8d B)  received %6d (%8d B)  rejected %d", r.name, r.sent, r.sentBytes, r.received, r.receivedBytes, r.rejected))
        end
    end,
})

if SERVER then
    Net.Receive("p_lib.diag", function(ply, data)
        if not PLib.Config.Get("p_lib.clientDiagnostics") then return end
        print(string.format("[p_lib diag] %s (%s) %s: %s", ply:Nick(), ply:SteamID64() or "?", data.source, string.gsub(data.text, "%c", " ")))
    end)
else
    local previous = PLib.LogSink
    PLib.LogSink = function(name, level, text)
        if previous then previous(name, level, text) end
        if level ~= "error" or not PLib.Config.Get("p_lib.clientDiagnostics") then return end
        Diag.sent = Diag.sent + 1
        if Diag.sent > 30 then return end
        Net.SendToServer("p_lib.diag", { source = Util.Utf8Truncate(name, 64), text = Util.Utf8Truncate(text, 600) })
    end
end
