local helpers = require("helpers")

local function client(group)
    local w, PLib = helpers.world()
    local ply = w:AddPlayer({ name = "Alice", group = group or "user" })
    w:Advance(1)
    return w, PLib, ply, w:Client(ply).env
end

local function both(w, ply, fn)
    fn(w.server.env.PLib)
    fn(w:Client(ply).env.PLib)
end

local function noise(seed, size)
    math.randomseed(seed)
    local parts = {}
    for i = 1, math.ceil(size / 8) do parts[i] = string.format("%08x", math.random(0, 0x7fffffff)) end
    return string.sub(table.concat(parts), 1, size)
end

describe("1.2.3 fixes", function()
    it("keeps secret settings out of logs, console output and players' menus", function()
        local w, PLib, ply, env = client("superadmin")
        both(w, ply, function(P)
            P.Config.Define("p_lib.probeKey", { type = "string", maxLength = 64, default = "", secret = true })
            P.Config.Define("p_lib.probeWebhookUrl", { type = "string", maxLength = 200, default = "" })
        end)
        PLib.Config.Set("p_lib.probeKey", "hunter2-secret")
        PLib.Config.Set("p_lib.probeWebhookUrl", "https://discord.com/api/webhooks/1/abc")
        w.server:RunCommand(nil, "p_lib config p_lib.probeKey")
        expect(w:LogContains("hunter2-secret")):toBe(false)
        expect(w:LogContains("webhooks/1/abc")):toBe(false)
        expect(w:LogContains("p_lib.probeKey = <hidden>")):toBe(true)
        env.PLib.Config.RequestAll()
        w:Advance(0.5)
        expect(env.PLib.Config.Get("p_lib.probeKey")):toBe("")
        expect(env.PLib.Config.IsDefault("p_lib.probeKey")):toBe(false)
        expect(env.PLib.Config.Get("p_lib.probeWebhookUrl")):toBe("")
        PLib.Config.Set("p_lib.probeKey", "another-secret")
        w:Advance(0.5)
        expect(env.PLib.Config.Get("p_lib.probeKey")):toBe("")
        PLib.Config.Reset("p_lib.probeKey")
        w:Advance(0.5)
        expect(env.PLib.Config.IsDefault("p_lib.probeKey")):toBe(true)
        expect(function()
            PLib.Config.Define("p_lib.probeLeak", { type = "string", default = "", secret = true, replicated = true })
        end):toThrow("cannot be secret and replicated")
        helpers.noFailures(w)
    end)

    it("sends settings larger than one network message", function()
        local w, PLib, ply, env = client()
        local list = {}
        for i = 1, 40 do list[i] = noise(i, 3000) end
        both(w, ply, function(P)
            P.Config.Define("p_lib.probeBig", { type = "list", of = { type = "string", maxLength = 4000 }, maxItems = 64, default = {}, replicated = true })
        end)
        PLib.Config.Set("p_lib.probeBig", list)
        w:Advance(0.5)
        expect(env.PLib.Config.Get("p_lib.probeBig")):toEqual(list)
        local late = w:AddPlayer({ name = "Late" })
        local lateEnv = w:Client(late).env
        lateEnv.PLib.Config.Define("p_lib.probeBig", { type = "list", of = { type = "string", maxLength = 4000 }, maxItems = 64, default = {}, replicated = true })
        PLib.Sync.SendConfig(late, false)
        w:Advance(1)
        expect(lateEnv.PLib.Config.Get("p_lib.probeBig")):toEqual(list)
        helpers.noFailures(w)
    end)

    it("sends one changed setting instead of every setting", function()
        local w, PLib, ply, env = client()
        local list = {}
        for i = 1, 10 do list[i] = noise(i, 2000) end
        both(w, ply, function(P)
            P.Config.Define("p_lib.probeBig", { type = "list", of = { type = "string", maxLength = 4000 }, maxItems = 64, default = {}, replicated = true })
            P.Config.Define("p_lib.probeSmall", { type = "int", default = 1, min = 0, max = 100, replicated = true })
        end)
        PLib.Config.Set("p_lib.probeBig", list)
        w:Advance(0.5)
        local before = w.bytes["p_lib.config"] or 0
        PLib.Config.Set("p_lib.probeSmall", 42)
        w:Advance(0.5)
        expect(env.PLib.Config.Get("p_lib.probeSmall")):toBe(42)
        expect(env.PLib.Config.Get("p_lib.probeBig")):toEqual(list)
        expect((w.bytes["p_lib.config"] or 0) - before < 200):toBe(true)
        PLib.Config.Reset("p_lib.probeSmall")
        w:Advance(0.5)
        expect(env.PLib.Config.Get("p_lib.probeSmall")):toBe(1)
        helpers.noFailures(w)
    end)

    it("compresses big json fields", function()
        local w, PLib, ply, env = client()
        both(w, ply, function(P) P.Net.Register("p_lib.probe.big", { dir = "toClient", fields = { { "data", "json" } } }) end)
        local got
        env.PLib.Net.Receive("p_lib.probe.big", function(data) got = data.data end)
        local payload = { text = string.rep("a", 150000), list = { 1, 2, 3 } }
        PLib.Net.Send("p_lib.probe.big", { data = payload }, ply)
        w:Advance(0.5)
        expect(got):toEqual(payload)
        helpers.noFailures(w)
    end)

    it("runs queries only once their table is ready on an asynchronous database", function()
        local w, PLib = helpers.world()
        local Storage = PLib.Storage
        local creates, slow, order = {}, nil, {}
        Storage.RegisterDriver("slow", function()
            slow = setmetatable({ queue = {}, ready = false, name = "slow" }, { __index = {
                CreateTable = function(_, tdef, done) creates[tdef.name] = done end,
                Select = function(_, tdef, _, cb) order[#order + 1] = "select " .. tdef.name cb({}) end,
            } })
            return slow
        end)
        w.server.env.file.Write("p_lib/database.json", '{"driver":"slow"}')
        Storage.Init()
        Storage.Define("probe_slow", { shared = true, columns = { { "id", "integer", primary = true } } })
        local got
        Storage.Select("probe_slow", {}, function(rows) got = rows end)
        Storage.MarkReady(slow)
        expect(got):toBeNil()
        expect(type(creates.probe_slow)):toBe("function")
        creates.probe_slow()
        expect(got ~= nil):toBe(true)
        Storage.Define("probe_slow", { shared = true, columns = { { "id", "integer", primary = true }, { "name", "text" } } })
        local again
        Storage.Select("probe_slow", {}, function(rows) again = rows end)
        expect(again):toBeNil()
        creates.probe_slow()
        expect(again ~= nil):toBe(true)
        expect(#order):toBe(2)
    end)

    it("groups SQLite writes in one transaction, nested or not", function()
        local w, PLib = helpers.world()
        local statements = {}
        local query = w.server.env.sql.Query
        w.server.env.sql.Query = function(text, ...)
            statements[#statements + 1] = text
            return query(text, ...)
        end
        local driver = PLib.Storage.drivers.sqlite({})
        expect(driver:Begin()):toBe(true)
        expect(driver:Begin()):toBe(true)
        driver:Commit()
        driver:Commit()
        expect(statements):toEqual({ "BEGIN", "COMMIT" })
        w.server.env.sql.Query = function() return false end
        expect(driver:Begin()):toBe(false)
        local ok, value = PLib.Storage.Batch(function(a) return a * 2 end, 21)
        expect(ok):toBe(true)
        expect(value):toBe(42)
        expect((PLib.Storage.Batch(function() error("boom") end))):toBe(false)
    end)

    it("closes a web view when its parent panel goes away", function()
        local w, _, _, env = client()
        local Web = env.PLib.Web
        local parent = env.vgui.Create("Panel")
        local closed = false
        local view = Web.Open("p_lib_lab.lab", { parent = parent, onClose = function() closed = true end })
        w:Advance(1)
        expect(Web.active[view]):toBe(true)
        parent:Remove()
        expect(closed):toBe(true)
        expect(Web.active[view]):toBeNil()
        local orphan = Web.Open("p_lib_lab.lab", { w = 50, h = 50 })
        w:Advance(1)
        orphan.panel.OnRemove = nil
        orphan.panel._valid = false
        orphan:Set("x", 1)
        w:Advance(0.2)
        expect(Web.active[orphan]):toBeNil()
        helpers.noLuaErrors(w)
    end)

    it("keeps both scaled sizes and a panel's own scale listener", function()
        local w, _, _, env = client()
        local UI = env.PLib.UI
        local panel = env.vgui.Create("Panel")
        local own = 0
        UI.On("ScaleChanged", panel, function() own = own + 1 end)
        UI.ScaledTall(panel, 30)
        UI.ScaledWide(panel, 200)
        env.PLib.Prefs.Set("p_lib_ui_scale", 1.2)
        w:Advance(0.1)
        expect(panel:GetTall()):toBe(UI.S(30))
        expect(panel:GetWide()):toBe(UI.S(200))
        expect(own):toBe(1)
        helpers.noFailures(w)
    end)

    it("chains animations from their callbacks", function()
        local w, _, _, env = client()
        local Anim = env.PLib.UI.Anim
        local target = {}
        for i = 1, 20 do Anim.To(target, "f" .. i, 1, 0.1) end
        Anim.To(target, "a", 1, 0.1, nil, function(t)
            Anim.To(t, "b", 1, 0.1, nil, function(t2) Anim.To(t2, "c", 1, 0.1) end)
        end)
        w:Advance(1)
        expect(target.a):toBe(1)
        expect(target.b):toBe(1)
        expect(target.c):toBe(1)
        expect(Anim.Count()):toBe(0)
        local emitter = env.PLib.Events.New()
        local calls = 0
        emitter:On("x", "first", function()
            for i = 1, 50 do emitter:On("x", "added" .. i, function() calls = calls + 1 end) end
        end)
        emitter:Emit("x")
        emitter:Emit("x")
        expect(calls):toBe(50)
        helpers.noFailures(w)
    end)

    it("reads preferences and the language from a cache that follows changes", function()
        local w, PLib, _, env = client()
        local Prefs, I18n = env.PLib.Prefs, env.PLib.I18n
        expect(Prefs.Get("p_lib_ui_blur")):toBe(true)
        expect(Prefs.Set("p_lib_ui_blur", false)):toBe(true)
        expect(Prefs.Get("p_lib_ui_blur")):toBe(false)
        env.RunConsoleCommand("p_lib_ui_blur", "1")
        expect(Prefs.Get("p_lib_ui_blur")):toBe(true)
        expect(I18n.GetLanguage()):toBe("en")
        env.RunConsoleCommand("p_lib_language", "fr")
        expect(I18n.GetLanguage()):toBe("fr")
        env.RunConsoleCommand("p_lib_language", "")
        PLib.Config.Set("p_lib.language", "de")
        w:Advance(0.5)
        expect(I18n.GetLanguage()):toBe("de")
        PLib.Config.Set("p_lib.useGameLanguage", true)
        w:Advance(0.5)
        env.GetConVar("gmod_language"):SetString("ru")
        expect(I18n.GetLanguage()):toBe("ru")
        helpers.noFailures(w)
    end)

    it("detects an integration once until the next refresh", function()
        local _, PLib = helpers.world()
        local Capabilities = PLib.Capabilities
        local calls = 0
        Capabilities.Provide("probecap", "probe", { detect = function() calls = calls + 1 return true end, Get = function() return 1 end })
        for _ = 1, 100 do expect(PLib.Capability("probecap", nil, "Get") ~= nil):toBe(true) end
        expect(calls):toBe(1)
        Capabilities.Refresh()
        PLib.Capability("probecap")
        expect(calls):toBe(2)
    end)

    it("opens entity screens near the player only, within the limit", function()
        local w, PLib, ply, env = client()
        PLib.Config.Set("p_lib.screensMax", 1)
        PLib.Config.Set("p_lib.screensUnload", 1)
        w:Advance(0.5)
        local Screens = env.PLib.Screens
        local function screen(x)
            local ent = { valid = true, pos = env.Vector(x, 0, 0) }
            function ent:IsValid() return self.valid end
            function ent:IsDormant() return false end
            function ent:GetPos() return self.pos end
            function ent:LocalToWorld(v) return self.pos + v end
            function ent:LocalToWorldAngles() return { Up = function() return env.Vector(1, 0, 0) end } end
            Screens.Attach(ent, { app = "p_lib_lab.screen" })
            return ent
        end
        local near, other = screen(50), screen(60)
        local far = screen(50000)
        w:Advance(0.5)
        expect(Screens.Count()):toBe(3)
        expect(Screens.Live()):toBe(1)
        expect(Screens.list[far].view):toBeNil()
        near.pos = env.Vector(50000, 0, 0)
        w:Advance(2)
        expect(Screens.list[near].view):toBeNil()
        expect(Screens.list[other].view ~= nil):toBe(true)
        expect(Screens.Live()):toBe(1)
        other.valid = false
        w:Advance(0.5)
        expect(Screens.Count()):toBe(2)
        expect(Screens.Live()):toBe(0)
        helpers.noFailures(w)
    end)
end)
