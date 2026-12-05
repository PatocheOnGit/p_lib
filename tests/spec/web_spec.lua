local helpers = require("helpers")

local function runWeb(w, ply)
    local client = w:Client(ply).env.PLib
    local results = {}
    client.Test.Run("p_lib_lab/web", function(suite, t) results[suite.id] = t end)
    w:Advance(30)
    return results, client
end

describe("web kit", function()
    it("runs every web suite for real (no skipped view)", function()
        local w = helpers.world()
        local ply = w:AddPlayer({ group = "superadmin", name = "Admin" })
        local results, client = runWeb(w, ply)
        for _, id in ipairs({ "p_lib_lab/web.bundles", "p_lib_lab/web.page", "p_lib_lab/web.view", "p_lib_lab/web.fallback", "p_lib_lab/web.navigation" }) do
            local t = results[id]
            expect(t ~= nil):toBe(true)
            if t.failed > 0 then error(id .. ": " .. table.concat(t.failures, "\n"), 0) end
        end
        expect(results["p_lib_lab/web.view"].passed >= 16):toBe(true)
        expect(client.Web.Supported()):toBe(true)
        helpers.noLuaErrors(w)
    end)

    it("sends one coalesced batch per frame to the page", function()
        local w = helpers.world()
        local ply = w:AddPlayer({ group = "user", name = "Player" })
        local env = w:Client(ply).env
        local Web = env.PLib.Web
        local view = Web.Open("p_lib_lab.lab", { w = 100, h = 100 })
        w:Advance(1)
        expect(view:IsReady()):toBe(true)
        local js = rawget(view.panel, "_js")
        local before = #js
        for i = 1, 50 do view:Set("counter", i) end
        view:Emit("ping", { n = 1 })
        w:Advance(0.2)
        expect(#js - before):toBe(1)
        local sent = js[#js]
        expect(sent:find('"value":50', 1, true) ~= nil):toBe(true)
        expect(sent:find('"value":49', 1, true) == nil):toBe(true)
        expect(sent:find("__plib.recv(", 1, true) ~= nil):toBe(true)
        view:Close()
        helpers.noLuaErrors(w)
    end)

    it("ignores the bridge of a closed view and of other panels", function()
        local w = helpers.world()
        local ply = w:AddPlayer({ group = "user", name = "Player" })
        local Web = w:Client(ply).env.PLib.Web
        local calls = 0
        local view = Web.Open("p_lib_lab.lab", { w = 100, h = 100, handlers = { hit = { fn = function() calls = calls + 1 end } } })
        w:Advance(1)
        local send = rawget(view.panel, "_functions")["plib.send"]
        send('{"t":"hit"}')
        expect(calls):toBe(1)
        view:Close()
        send('{"t":"hit"}')
        expect(calls):toBe(1)
    end)

    it("opens the lab showcase from the console", function()
        local w = helpers.world()
        local ply = w:AddPlayer({ group = "user", name = "Player" })
        local PLib = w:Client(ply).env.PLib
        w:ClientCommand(ply, "p_lib_lab web")
        w:Advance(1)
        helpers.noLuaErrors(w)
        local view = PLib.Get("p_lib_lab").LabWeb.view
        expect(view ~= nil and view:IsReady()):toBe(true)
        expect(#PLib.Serialize.ToJS(view.initialState) > 50000):toBe(true)
        w:Advance(2.5)
        local js = rawget(view.panel, "_js")
        local live = false
        for _, chunk in ipairs(js) do if chunk:find("server.time", 1, true) then live = true end end
        if not live then error("no live update: " .. table.concat(w:Errors(), "\n"), 0) end
        view.frame:Close()
        w:Advance(1)
        expect(PLib.Web.active[view]):toBe(nil)
        helpers.noLuaErrors(w)
    end)

    it("refuses a page above the SetHTML limit", function()
        local w = helpers.world()
        local ply = w:AddPlayer({ group = "user", name = "Player" })
        local Web = w:Client(ply).env.PLib.Web
        Web.AddChunk("p_lib_lab.huge", 1, 1, "h", string.rep("x", Web.MAX_PAGE))
        Web.RegisterApp("p_lib_lab.huge", {})
        local view = Web.Open("p_lib_lab.huge", {})
        expect(view.fallback):toBe(true)
        expect(view.reason):toBe("size")
    end)

    it("falls back when the server disables web interfaces", function()
        local w, PLib = helpers.world()
        PLib.Config.Set("p_lib.webEnabled", false)
        local ply = w:AddPlayer({ group = "user", name = "Player" })
        w:Advance(1)
        local Web = w:Client(ply).env.PLib.Web
        local ok, reason = Web.Supported()
        expect(ok):toBe(false)
        expect(reason):toBe("disabled")
        local view = Web.Open("p_lib_lab.lab", {})
        expect(view.fallback):toBe(true)
    end)
end)
