local helpers = require("helpers")

local function finish(summary)
    expect(summary ~= nil):toBe(true)
    if summary.failed > 0 then error(summary.failed .. " failure(s):\n" .. table.concat(summary.failures, "\n"), 2) end
    expect(summary.passed > 0):toBe(true)
end

describe("lab suites run offline", function()
    it("passes every server suite", function()
        local w, PLib = helpers.world()
        w:AddPlayer({ name = "BotOne", bot = true })
        w:AddPlayer({ name = "BotTwo", bot = true })
        local summary
        PLib.Test.RunServer("p_lib_lab/"):Then(function(s) summary = s end)
        w:Advance(15)
        finish(summary)
        helpers.noLuaErrors(w)
    end)

    it("passes every client suite for a superadmin", function()
        local w = helpers.world()
        local ply = w:AddPlayer({ group = "superadmin", name = "Admin" })
        local client = w:Client(ply).env.PLib
        local summary
        client.Test.RunClient("p_lib_lab/"):Then(function(s) summary = s end)
        w:Advance(90)
        finish(summary)
        helpers.noLuaErrors(w)
    end)

    it("passes every client suite for a regular player", function()
        local w = helpers.world()
        local ply = w:AddPlayer({ group = "user", name = "Regular" })
        local client = w:Client(ply).env.PLib
        local summary
        client.Test.RunClient("p_lib_lab/client"):Then(function(s) summary = s end)
        w:Advance(90)
        finish(summary)
    end)

    it("reads p_lib_lab run client as the realm, not as a filter", function()
        local w, PLib = helpers.world()
        local ply = w:AddPlayer({ group = "superadmin", name = "Admin" })
        local client = w:Client(ply).env.PLib
        local server, clientFilters = {}, {}
        PLib.Test.RunServer = function(f) server[#server + 1] = f end
        client.Test.RunClient = function(f) clientFilters[#clientFilters + 1] = f end
        w:ClientCommand(ply, "p_lib_lab run client")
        w:Advance(0.5)
        expect(#server):toBe(0)
        expect(clientFilters[1]):toBe("p_lib_lab/")
        w:ClientCommand(ply, "p_lib_lab run web client")
        w:Advance(0.5)
        expect(clientFilters[2]):toBe("p_lib_lab/web")
        w:ClientCommand(ply, "p_lib_lab run server")
        w:Advance(0.5)
        expect(server[1]):toBe("p_lib_lab/")
        expect(#clientFilters):toBe(2)
    end)
end)
