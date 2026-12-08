local helpers = require("helpers")

local function client(group)
    local w, PLib = helpers.world()
    local ply = w:AddPlayer({ name = "Alice", group = group or "user" })
    w:Advance(1)
    return w, PLib, ply, w:Client(ply).env
end

describe("1.2.2 polish", function()
    it("saves a settings text field when it loses focus", function()
        local w, _, _, env = client()
        local commits = {}
        local def = { type = "string", maxLength = 8, default = "" }
        local entry = env.PLib.UI.Hub.Editor(nil, def, "old", function(v) commits[#commits + 1] = v end)
        entry:SetValue("new")
        entry:OnLoseFocus()
        entry:OnEnter()
        expect(commits):toEqual({ "new" })
        entry:SetValue("far too long")
        entry:OnLoseFocus()
        expect(#commits):toBe(1)
        helpers.noFailures(w)
    end)

    it("keeps a widened dropdown menu on screen", function()
        local w, _, _, env = client()
        local UI = env.PLib.UI
        local dropdown = env.vgui.Create("PLib.Dropdown")
        dropdown:SetOptions({ { value = 1, label = "One" }, { value = 2, label = "Two" } })
        dropdown:SetSize(600, 30)
        dropdown.LocalToScreen = function() return env.ScrW() - 20, 100 end
        local menu
        local open = UI.Menu
        UI.Menu = function(...) menu = open(...) return menu end
        dropdown:DoClick()
        UI.Menu = open
        local x = menu:GetPos()
        expect(x + menu:GetWide() <= env.ScrW()):toBe(true)
        helpers.noFailures(w)
    end)

    it("prints toasts with the name of the addon", function()
        local w, PLib, ply, env = client()
        PLib.Notify(ply, "p_lib_lab", "lab.refused", nil, PLib.NOTIFY_INFO)
        w:Advance(0.5)
        expect(w:LogContains("[p_lib_lab]", "client:Alice")):toBe(true)
    end)

    it("answers rate when a request comes too often", function()
        local w, PLib, _, env = client()
        for _, P in ipairs({ PLib, env.PLib }) do
            P.Net.RegisterRequest("p_lib.probe.slow", { rate = { 1, 0.01 }, reply = { { "x", "u8" } } })
        end
        PLib.Net.Answer("p_lib.probe.slow", function() return true, { x = 1 } end)
        local results = {}
        for i = 1, 2 do
            env.PLib.Net.Request("p_lib.probe.slow", {}, function(ok, err) results[i] = ok and "ok" or err end)
        end
        w:Advance(0.5)
        expect(results):toEqual({ "ok", "rate" })
    end)

    it("writes a report for support", function()
        local w, PLib = helpers.world()
        local text = table.concat(PLib.Report(), "\n")
        expect(string.find(text, "p_lib " .. PLib.VERSION, 1, true) ~= nil):toBe(true)
        expect(string.find(text, "addons:", 1, true) ~= nil):toBe(true)
        expect(string.find(text, "p_lib_lab", 1, true) ~= nil):toBe(true)
        w.server:RunCommand(nil, "p_lib report")
        expect(w.server.env.file.Exists("p_lib/report.txt", "DATA")):toBe(true)
        helpers.noFailures(w)
    end)
end)
