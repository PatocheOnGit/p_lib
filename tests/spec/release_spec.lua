local helpers = require("helpers")
local World = require("mocks.world")
local fs = require("fs")

local function packaged()
    return fs.exists("dist/p_lib/lua/p_lib_packed/p_lib_sh_1.lua") and fs.exists("dist/p_lib_lab/lua/p_lib_packed/p_lib_lab_sh_1.lua")
end

describe("release build", function()
    it("boots the packaged p_lib and lab from their bundles (run tools/package.lua first)", function()
        if not packaged() then return print("    (skipped: dist/ not built)") end
        local w = World.new({ roots = { "dist/p_lib/lua/", "dist/p_lib_lab/lua/" }, content = true })
        w:Boot()
        local PLib = w.server.env.PLib
        helpers.noLuaErrors(w)
        expect(PLib.Build ~= "dev"):toBe(true)
        expect(#PLib.Addons.problems):toBe(0)
        expect(PLib.Get("p_lib_lab") ~= nil):toBe(true)
        w:AddPlayer({ name = "BotOne", bot = true })
        w:AddPlayer({ name = "BotTwo", bot = true })
        local summary
        PLib.Test.RunServer("p_lib_lab/"):Then(function(s) summary = s end)
        w:Advance(20)
        if summary and summary.failed > 0 then error(table.concat(summary.failures, "\n"), 0) end
        expect(summary ~= nil and summary.passed > 100):toBe(true)
        local ply = w:AddPlayer({ group = "superadmin", name = "Admin" })
        w:Advance(1)
        local client = w:Client(ply).env.PLib
        expect(client.Build):toBe(PLib.Build)
        expect(client.Web.HasBundle("p_lib.runtime")):toBe(true)
        local clientSummary
        client.Test.RunClient("p_lib_lab/"):Then(function(s) clientSummary = s end)
        w:Advance(90)
        if clientSummary and clientSummary.failed > 0 then error(table.concat(clientSummary.failures, "\n"), 0) end
        expect(clientSummary ~= nil and clientSummary.passed > 100):toBe(true)
        helpers.noLuaErrors(w)
    end)

    it("reports a release and a development copy installed together", function()
        if not packaged() then return print("    (skipped: dist/ not built)") end
        local w = World.new({ roots = { "dist/p_lib/lua/", "p_lib/lua/", "dist/p_lib_lab/lua/" } })
        w:Boot()
        local found = false
        for _, entry in ipairs(w.server.env.PLib.Addons.problems) do
            if entry.text:find("development copy", 1, true) then found = true end
        end
        expect(found):toBe(true)
    end)
end)
