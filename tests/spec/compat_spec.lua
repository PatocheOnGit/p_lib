local helpers = require("helpers")
local World = require("mocks.world")

local PNG = "\137PNG\r\n\26\n" .. string.rep("x", 32)

local function both(w, ply, fn)
    fn(w.server.env.PLib)
    fn(w:Client(ply).env.PLib)
end

describe("1.1 compatibility and tooling", function()
    it("names binary modules for the realm and platform", function()
        local w, PLib = helpers.world()
        local ply = w:AddPlayer({ name = "Alice" })
        local arch = "linux64"
        expect(PLib.Util.Platform()):toBe(arch)
        expect(PLib.Util.BinaryModule("mysqloo")):toBe("gmsv_mysqloo_" .. arch .. ".dll")
        expect(w:Client(ply).env.PLib.Util.BinaryModule("x")):toBe("gmcl_x_" .. arch .. ".dll")
    end)

    it("tells which MySQLOO file is missing", function()
        local w = World.new({ data = { ["p_lib/database.json"] = '{"driver":"mysql"}' } })
        w:Boot()
        w:Advance(1)
        expect(w:LogContains("gmsv_mysqloo_")):toBe(true)
    end)

    it("sends players with the player codec and refuses anything else", function()
        local w, PLib = helpers.world()
        local alice = w:AddPlayer({ name = "Alice" })
        local bob = w:AddPlayer({ name = "Bob" })
        both(w, alice, function(P)
            P.Net.Register("plab.poke", { dir = "toServer", fields = { { "target", "player" } } })
            P.Net.Register("plab.maybe", { dir = "toServer", fields = { { "target", "player", { optional = true } } } })
        end)
        local got = {}
        PLib.Net.Receive("plab.poke", function(_, data) got.poke = data.target end)
        PLib.Net.Receive("plab.maybe", function(_, data) got.maybe = data.target end)
        local client = w:Client(alice).env.PLib
        client.Net.SendToServer("plab.poke", { target = bob })
        w:Pump()
        expect(got.poke):toBe(bob)
        client.Net.SendToServer("plab.poke", { target = nil })
        w:Pump()
        expect(PLib.Net.AbuseCount(alice)):toBe(1)
        client.Net.SendToServer("plab.maybe", { target = nil })
        w:Pump()
        expect(got.maybe ~= nil and not w.server.env.IsValid(got.maybe)):toBe(true)
        expect(PLib.Net.messages["plab.poke"].maxBits):toBe(8)
    end)

    it("lets an addon declare its own image hosts, which the owner can turn off", function()
        local w = helpers.world()
        local ply = w:AddPlayer({ name = "Alice" })
        both(w, ply, function(P) P.Get("p_lib_lab").Images.Hosts({ "cdn.example.org" }) end)
        w.httpClient = function() return PNG, 200 end
        local client = w:Client(ply).env.PLib
        local ok, refused
        client.Images.Get("https://cdn.example.org/a.png"):Then(nil, function() refused = true end)
        client.Get("p_lib_lab").Images.Get("https://cdn.example.org/b.png"):Then(function() ok = true end)
        w:Advance(1)
        expect(refused):toBe(true)
        expect(ok):toBe(true)
        client.Config.Override("p_lib.addonImageHosts", false)
        local blocked
        client.Get("p_lib_lab").Images.Get("https://cdn.example.org/c.png"):Then(nil, function() blocked = true end)
        w:Advance(1)
        expect(blocked):toBe(true)
    end)

    it("uses gmsv_reqwest when it is installed, and HTTP when asked to", function()
        local w, PLib = helpers.world()
        local used = {}
        w.server.env.reqwest = function(req)
            used[#used + 1] = "reqwest"
            req.success(200, "ok", {})
            return true
        end
        local http = w.server.env.HTTP
        w.server.env.HTTP = function(req)
            used[#used + 1] = "gmod"
            return http(req)
        end
        PLib.Config.Override("p_lib.httpEnabled", true)
        PLib.Config.Override("p_lib.httpHosts", { "api.example.org" })
        w:Advance(1)
        local code
        PLib.Http.Get("https://api.example.org/status"):Then(function(res) code = res.code end)
        w:Advance(1)
        expect(code):toBe(200)
        expect(used[1]):toBe("reqwest")
        expect(select(2, PLib.Http.Backend())):toBe("reqwest")
        PLib.Config.Override("p_lib.httpBackend", "gmod")
        PLib.Http.Get("https://api.example.org/status")
        w:Advance(1)
        expect(used[2]):toBe("gmod")
    end)

    it("provides the engine functions addons commonly use", function()
        local w = helpers.world()
        local ply = w:AddPlayer({ name = "Alice" })
        local env = w:Client(ply).env
        expect(env.isentity(ply)):toBe(true)
        expect(env.isentity("x")):toBe(false)
        expect(type(env.FrameNumber())):toBe("number")
        expect(env.color_black.r):toBe(0)
        w.timeout = { true, 7 }
        local timingOut, since = env.GetTimeoutInfo()
        expect(timingOut and since):toBe(7)
        local keys = {}
        for k in env.SortedPairsByValue({ a = 3, b = 1, c = 2 }) do keys[#keys + 1] = k end
        expect(keys):toEqual({ "b", "c", "a" })
        local entry = env.vgui.Create("DTextEntry")
        entry:SetText("hello")
        expect(entry:GetValue()):toBe("hello")
        expect(env.IsValid(ply:GetActiveWeapon())):toBe(false)
        helpers.noFailures(w)
    end)
end)
