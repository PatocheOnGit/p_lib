local A = PLib.Get("p_lib_lab")
local Bench, Async, Web = PLib.Bench, PLib.Async, PLib.Web

local Kit = {}
A.WebKitBench = Kit

local function openOnce()
    local p = Async.Promise()
    local started = SysTime()
    local view
    view = Web.Open("p_lib_lab.lab", {
        w = 480, h = 320,
        onReady = function(v)
            local ms = (SysTime() - started) * 1000
            v:Close()
            p:Resolve({ ms = ms, pooled = v.pooled == true })
        end,
    })
    if view.fallback then p:Reject("fallback: " .. tostring(view.reason)) end
    return Async.Timeout(p, 10, "timeout")
end

function Kit.Open(count)
    count = count or 5
    return Async.Run(function()
        local fresh, pooled = {}, {}
        local poolSize = PLib.Config.Get("p_lib.webPool")
        for i = 1, count do
            for j = #Web.pool, 1, -1 do
                if IsValid(Web.pool[j]) then Web.pool[j]:Remove() end
                Web.pool[j] = nil
            end
            local r = Async.Await(openOnce())
            fresh[i] = math.floor(r.ms * 10) / 10
            Async.Await(Async.Delay(0.3))
        end
        if poolSize > 0 then
            for i = 1, count do
                Web.Prewarm()
                Async.Await(Async.Delay(1.5))
                local r = Async.Await(openOnce())
                pooled[i] = r.pooled and math.floor(r.ms * 10) / 10 or -1
            end
        end
        local data = {
            freshMs = { median = PLib.Math.Median(fresh), samples = fresh },
            pooledMs = poolSize > 0 and { median = PLib.Math.Median(pooled), samples = pooled } or "webPool = 0",
            runtimeKb = math.floor(#(Web.Bundle("p_lib.runtime") or "") / 1024),
            appKb = math.floor(#(Web.Bundle("p_lib_lab.lab") or "") / 1024),
        }
        Bench.Report("web.kit_open", data)
        return data
    end)
end

local SIZES = { 256, 1024, 2048, 4096, 8192 }

function Kit.PageSize()
    return Async.Run(function()
        local results = {}
        for _, kb in ipairs(SIZES) do
            local p = Async.Promise()
            local panel = vgui.Create("DHTML")
            panel:SetSize(64, 64)
            local padding = string.rep("x", kb * 1024)
            local started = SysTime()
            panel:AddFunction("lab", "size", function(n) if p:IsPending() then p:Resolve(tonumber(n) or 0) end end)
            function panel:OnDocumentReady()
                self:AddFunction("lab", "size", function(n) if p:IsPending() then p:Resolve(tonumber(n) or 0) end end)
                self:RunJavascript("lab.size(document.getElementById('pad').textContent.length)")
            end
            panel:SetHTML("<!DOCTYPE html><html><body><div id=\"pad\">" .. padding .. "</div></body></html>")
            local ok, n = pcall(Async.Await, Async.Timeout(p, 10, "timeout"))
            results[kb .. " KB"] = ok and (n == #padding and string.format("ok in %d ms", (SysTime() - started) * 1000) or ("truncated to " .. tostring(n))) or tostring(n)
            panel:Remove()
            Async.Await(Async.Delay(0.3))
        end
        Bench.Report("web.page_size", results)
        return results
    end)
end

local COMMANDS = {
    bench_web_kit = function() return Kit.Open(5) end,
    bench_web_size = Kit.PageSize,
}

for name, fn in pairs(COMMANDS) do
    A.Commands.Add(name, {
        realm = "client",
        privilege = "run",
        help = "commands.bench",
        run = function()
            local ok, err = pcall(fn)
            if not ok then Bench.Report(name, { error = tostring(err) }) end
        end,
    })
end
