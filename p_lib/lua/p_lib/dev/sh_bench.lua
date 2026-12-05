local Bench = { results = {} }
PLib.Bench = Bench

local Net, Util = PLib.Net, PLib.Util

Net.Register("p_lib.bench.report", {
    dir = "toServer",
    rate = { 20, 2 },
    privilege = "p_lib.dev",
    fields = { { "name", "str", { max = 64, pattern = "^[%w_%.%-]+$" } }, { "json", "str", { max = 8000, raw = true } } },
})

function Bench.Measure(fn, iterations, batches)
    iterations = iterations or 1000
    batches = batches or 5
    local times = {}
    for b = 1, batches do
        local started = SysTime()
        for _ = 1, iterations do fn() end
        times[b] = (SysTime() - started) / iterations * 1e6
    end
    table.sort(times)
    return { iterations = iterations * batches, us = PLib.Math.Round(times[math.ceil(batches / 2)], 3), best = PLib.Math.Round(times[1], 3) }
end

function Bench.Report(name, data)
    Bench.results[name] = data
    local json = util.TableToJSON(data) or "{}"
    print("[p_lib bench] " .. name .. " " .. json)
    if CLIENT and PLib.Perm.Has(LocalPlayer(), "p_lib.dev") then
        Net.SendToServer("p_lib.bench.report", { name = name, json = Util.Utf8Truncate(json, 8000) })
    end
end

if SERVER then
    Net.Receive("p_lib.bench.report", function(ply, data)
        print("[p_lib bench] " .. ply:Nick() .. " " .. data.name .. " " .. data.json)
    end)
end
