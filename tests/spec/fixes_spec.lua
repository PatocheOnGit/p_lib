local helpers = require("helpers")

local function client(group)
    local w, PLib = helpers.world()
    local ply = w:AddPlayer({ name = "Alice", group = group or "user" })
    w:Advance(1)
    return w, PLib, ply, w:Client(ply).env
end

describe("1.2.1 fixes", function()
    it("keeps audio streams on the allowed domains", function()
        local _, PLib = helpers.world()
        PLib.Config.Set("p_lib.audioDomains", { "radio.example.com" })
        local allowed = PLib.Audio.IsAllowedURL
        expect(allowed("https://radio.example.com/live.mp3")):toBe(true)
        expect(allowed("https://radio.example.com:8000/live")):toBe(true)
        expect(allowed("https://radio.example.com@evil.com/live.mp3")):toBe(false)
        expect(allowed("https://user:pass@radio.example.com/live.mp3")):toBe(false)
        expect(allowed("https://radio.example.com/live.mp3\r\nX-Evil: 1")):toBe(false)
        expect(allowed("https://radio.example.com\\@evil.com/")):toBe(false)
        expect(allowed("http://radio.example.com/live.mp3")):toBe(false)
    end)

    it("sets text settings that look like numbers from the console", function()
        local w, PLib = helpers.world()
        w.server:RunCommand(nil, 'p_lib config p_lib.workshopId "123456789"')
        expect(PLib.Config.Get("p_lib.workshopId")):toBe("123456789")
        w.server:RunCommand(nil, "p_lib config p_lib.workshopId 987654321")
        expect(PLib.Config.Get("p_lib.workshopId")):toBe("987654321")
        w.server:RunCommand(nil, 'p_lib config p_lib.chatPrefixes ["!","/","."]')
        expect(PLib.Config.Get("p_lib.chatPrefixes")):toEqual({ "!", "/", "." })
        w.server:RunCommand(nil, "p_lib config p_lib.streamChunksPerSecond 12")
        expect(PLib.Config.Get("p_lib.streamChunksPerSecond")):toBe(12)
        helpers.noFailures(w)
    end)

    it("reads SteamIDs typed in the console", function()
        local w, PLib = helpers.world()
        local got
        PLib.Commands.Root("probe", "p_lib")
        PLib.Commands.Add("probe", "who", { args = { { "id", "steamid" } }, run = function(_, args) got = args.id end })
        w.server:RunCommand(nil, "probe who STEAM_0:1:12345")
        expect(got):toBe("76561197960290419")
        helpers.noFailures(w)
    end)

    it("answers a refused request right away", function()
        local w, PLib, _, env = client()
        for _, P in ipairs({ PLib, env.PLib }) do
            P.Perm.Register("p_lib.probe", "superadmin", "probe")
            P.Net.RegisterRequest("p_lib.probe.req", { privilege = "p_lib.probe", reply = { { "x", "u8" } } })
        end
        PLib.Net.Answer("p_lib.probe.req", function() return true, { x = 1 } end)
        local ok, err
        env.PLib.Net.Request("p_lib.probe.req", {}, function(a, b) ok, err = a, b end)
        w:Advance(0.5)
        expect(ok):toBe(false)
        expect(err):toBe("denied")
        expect(PLib.Net.AbuseCount(w.players[1]) > 0):toBe(true)
    end)

    it("creates the shared tables before replaying queries when the database is unreachable", function()
        local w, PLib = helpers.world()
        local Storage = PLib.Storage
        local fail
        Storage.RegisterDriver("probe", function(_, onFailure)
            fail = onFailure
            return setmetatable({ queue = {}, ready = false, name = "probe" }, { __index = function() return function() end end })
        end)
        w.server.env.file.Write("p_lib/database.json", '{"driver":"probe"}')
        Storage.Init()
        local order = {}
        local sqlite = Storage.localDriver
        local create, select = sqlite.CreateTable, sqlite.Select
        sqlite.CreateTable = function(self, tdef, done) order[#order + 1] = "create " .. tdef.name return create(self, tdef, done) end
        sqlite.Select = function(self, tdef, q, cb) order[#order + 1] = "select " .. tdef.name return select(self, tdef, q, cb) end
        Storage.Define("probe_shared", { shared = true, columns = { { "id", "integer", primary = true } } })
        local done
        Storage.Select("probe_shared", {}, function(rows) done = rows ~= nil end)
        expect(done):toBeNil()
        fail("connection refused")
        local created, selected
        for i, entry in ipairs(order) do
            if entry == "create probe_shared" and not created then created = i end
            if entry == "select probe_shared" then selected = i end
        end
        expect(created ~= nil and selected ~= nil and created < selected):toBe(true)
        expect(done):toBe(true)
    end)

    it("refreshes a preference row after a change or a reset", function()
        local w, _, _, env = client()
        local Hub = env.PLib.UI.Hub
        local frame = Hub.Open("prefs")
        w:Advance(0.5)
        local row = frame.rows.p_lib_ui_blur
        expect(row ~= nil):toBe(true)
        local laidOut = 0
        local invalidate = row.InvalidateLayout
        row.InvalidateLayout = function(self, ...) laidOut = laidOut + 1 return invalidate(self, ...) end
        row.editor:SetValue(false)
        expect(env.PLib.Prefs.Get("p_lib_ui_blur")):toBe(false)
        expect(laidOut > 0):toBe(true)
        row.reset:DoClick()
        expect(env.PLib.Prefs.Get("p_lib_ui_blur")):toBe(true)
        expect(row.editor:GetValue()):toBe(true)
        helpers.noFailures(w)
    end)

    it("forgets removed panels that listened to an event", function()
        local _, _, _, env = client()
        local emitter = env.PLib.Events.New()
        for _ = 1, 200 do
            local panel = env.vgui.Create("Panel")
            emitter:On("ScaleChanged", panel, function() end)
            panel:Remove()
        end
        local kept = 0
        for _ in pairs(emitter.listeners.ScaleChanged) do kept = kept + 1 end
        expect(kept < 64):toBe(true)
        emitter:On("ScaleChanged", "named", function() end)
        expect(emitter.listeners.ScaleChanged.named ~= nil):toBe(true)
    end)
end)
