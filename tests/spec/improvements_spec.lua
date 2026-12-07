local helpers = require("helpers")

local function client()
    local w = helpers.world()
    local ply = w:AddPlayer({ name = "Alice", group = "superadmin" })
    w:Advance(1)
    return w, ply, w:Client(ply).env
end

describe("1.2 improvements", function()
    it("reads [\"\"] as the label of a group of phrases", function()
        local PLib = select(2, helpers.world())
        PLib.I18n.Add("en", { config = { mode = { [""] = "Mode", desc = "How it works", fast = "Fast" } } }, "demo")
        expect(PLib.I18n.T("demo", "config.mode")):toBe("Mode")
        expect(PLib.I18n.T("demo", "config.mode.desc")):toBe("How it works")
        expect(PLib.I18n.T("demo", "config.mode.fast")):toBe("Fast")
    end)

    it("fails the tests when an addon does not load", function()
        local w = helpers.world()
        w.logs[#w.logs + 1] = { realm = "client:Alice", text = "[p_lib] demo: failed to load: boom" }
        expect(pcall(helpers.noFailures, w)):toBe(false)
        expect(#w:Errors()):toBe(1)
    end)

    it("shows categories, descriptions and choice labels in the settings hub", function()
        local w, _, env = client()
        local PLib = env.PLib
        PLib.Config.Define("demo.mode", { type = "enum", values = { "fast", "safe" }, default = "safe", category = "speed" })
        PLib.Config.Define("demo.name", { type = "string", default = "", category = "general" })
        PLib.I18n.Add("en", { config = {
            mode = { [""] = "Mode", desc = "How it works", fast = "Fast" },
            category = { speed = "Speed" },
        } }, "demo")
        local specs = PLib.UI.Hub.Specs("demo")
        expect(specs[1].label):toBe("Mode")
        expect(specs[1].description):toBe("How it works")
        expect(specs[1].valueLabel("fast")):toBe("Fast")
        expect(specs[1].valueLabel("safe")):toBe("safe")
        expect(specs[1].categoryLabel):toBe("Speed")
        expect(specs[2].description):toBeNil()
        expect(specs[2].categoryLabel):toBe("General")
        PLib.UI.Hub.Open("p_lib")
        w:Advance(1)
        helpers.noFailures(w)
    end)

    it("hides narrow table columns and lets cells draw themselves", function()
        local w, _, env = client()
        local tbl = env.vgui.Create("PLib.Table")
        local painted
        tbl:SetColumns({
            { key = "name", label = "Name", paint = function(row, x, y, width, h, hovered) painted = { row.name, hovered } end },
            { key = "staff", label = "Staff", minWidth = 700 },
        })
        tbl:SetSize(400, 300)
        expect(#tbl:VisibleColumns(390)):toBe(1)
        expect(#tbl:VisibleColumns(900)):toBe(2)
        tbl:PaintRow({ name = "Bob" }, 1, 0, 0, 390, 30, true, false)
        expect(painted):toEqual({ "Bob", true })
        tbl:PaintHeader(400, 30)
        helpers.noFailures(w)
    end)

    it("draws an icon at the start of a text entry", function()
        local w, _, env = client()
        local entry = env.vgui.Create("PLib.TextEntry")
        entry:SetLeadingIcon("search")
        entry:SetPlaceholder("Search")
        entry:Paint(200, 34)
        expect(entry.leadingIcon):toBe("search")
        helpers.noFailures(w)
    end)

    it("explains player preferences in plain words", function()
        local w, _, env = client()
        local PLib = env.PLib
        local Hub = PLib.UI.Hub
        local specs = Hub.Specs("prefs")
        local byKey, groups = {}, {}
        for _, spec in ipairs(specs) do
            byKey[spec.key] = spec
            if groups[#groups] ~= spec.categoryLabel then groups[#groups + 1] = spec.categoryLabel end
        end
        expect(byKey.p_lib_language.label):toBe("Language")
        expect(byKey.p_lib_language.valueLabel("")):toBe("Server default")
        expect(byKey.p_lib_ui_scale.description ~= nil):toBe(true)
        expect(byKey.p_lib_ui_scale.hideKey):toBe(true)
        expect(byKey.p_lib_web_dev):toBeNil()
        expect(byKey.p_lib_ui_derma):toBeNil()
        expect(groups[1]):toBe("General")
        expect(groups[2]):toBe("Interface")
        expect(specs[1].key):toBe("p_lib_language")

        local committed
        local key = Hub.Editor(nil, PLib.Prefs.defs.p_lib_palette_key, 0, function(v) committed = v end)
        key:DoClick()
        expect(key.capturing):toBe(true)
        key:DoRightClick()
        expect(committed):toBe(0)
        local slider = Hub.Editor(nil, PLib.Prefs.defs.p_lib_volume_music, 0.5, function() end)
        expect(slider.format(0.5)):toBe("50 %")
        local theme = Hub.Editor(nil, PLib.Prefs.defs.p_lib_ui_theme, "", function() end)
        expect(theme.options[1].label):toBe("Server default")

        env.GetConVar("p_lib_language"):SetString("fr")
        expect(Hub.Specs("prefs")[1].label):toBe("Langue")
        Hub.Open("prefs")
        w:Advance(1)
        helpers.noFailures(w)
    end)

    it("provides the player and engine functions of admin addons", function()
        local w = helpers.world()
        local ply = w:AddPlayer({ name = "Bob" })
        local env = w.server.env
        expect(#env.util.SHA256("x")):toBe(64)
        expect(env.sql.TableExists("nothing")):toBe(false)
        expect(env.vector_origin.z):toBe(0)
        expect(env.MOVETYPE_NOCLIP):toBe(8)
        ply:Freeze(true)
        ply:KillSilent()
        ply:Kick("bye")
        expect(ply:IsFrozen() and not ply:Alive() and ply.kicked):toBe("bye")
        expect(type(ply:IPAddress())):toBe("string")
        expect(w:Client(ply).env.CreateMaterial("x"):IsError() ~= nil):toBe(true)
    end)
end)
