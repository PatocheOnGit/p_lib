local A = PLib.Get("p_lib_lab")
local Suite = PLib.Test.Suite
local UI = PLib.UI

local COMPONENTS = {
    "PLib.Frame", "PLib.Button", "PLib.IconButton", "PLib.Label", "PLib.Toggle", "PLib.Checkbox", "PLib.Slider",
    "PLib.TextEntry", "PLib.Dropdown", "PLib.Tabs", "PLib.ScrollPanel", "PLib.VirtualList", "PLib.Table", "PLib.Pager",
    "PLib.Progress", "PLib.Spinner", "PLib.Badge", "PLib.Grid", "PLib.Stack", "PLib.Card", "PLib.Sidebar", "PLib.Avatar",
}

Suite("p_lib_lab", "ui.theme", { realm = "client" }, function(t)
    local Theme = UI.Theme
    for _, id in ipairs({ "dark", "light", "contrast" }) do
        t:Check("theme " .. id .. " complete", Theme.themes[id] and Theme.Validate(Theme.themes[id]))
    end
    t:Check("inherits from its base", Theme.Register("p_lib_lab_test", { base = "dark", colors = { primary = Color(1, 2, 3) }, radius = 2 }))
    local test = Theme.themes.p_lib_lab_test
    t:Check("override applied", test.colors.primary.r == 1 and test.radius == 2)
    t:Check("base kept", test.colors.bg.r == Theme.themes.dark.colors.bg.r)
    t:Check("accent generates readable text", PLib.Color.Contrast(Theme.themes.dark.colors.text, Theme.themes.dark.colors.bg) >= 7)
    t:Check("active theme", Theme.Get() ~= nil and Theme.Color("primary") ~= nil)
end)

Suite("p_lib_lab", "ui.scale_fonts", { realm = "client" }, function(t)
    t:Near("1080p scale", UI.ComputeScale(1080, 1), 1)
    t:Near("4K scale capped", UI.ComputeScale(2160, 1.25), 2.5)
    t:Near("small screen floor", UI.ComputeScale(600, 1), 0.75)
    t:Check("S never returns 0 for non-zero", UI.S(0.1) ~= 0)
    local font = UI.Fonts.Get("md", "semibold")
    t:Check("font cached", UI.Fonts.Get("md", "semibold") == font)
    t:Check("font name", string.find(font, "^PLib%.") ~= nil)
    t:Check("breakpoint", ({ compact = true, normal = true, wide = true })[UI.Breakpoint()] == true)
end)

Suite("p_lib_lab", "ui.layout", { realm = "client" }, function(t)
    local L = UI.Layout
    local slots = L.Distribute(100, { { size = 20 }, { grow = 1 }, { grow = 1 } }, 10)
    t:Check("distribute", slots[1].size == 20 and slots[2].size == 30 and slots[3].offset == 70, slots)
    local first, last = L.VisibleRange(95, 100, 10, 1000)
    t:Check("visible range", first == 10 and last == 20)
    t:Equal("column widths", L.ColumnWidths({ { ratio = 1 }, { ratio = 3 } }, 100), { 25, 75 })
    t:Equal("grid columns", L.GridColumns(500, 100, 10), 4)
end)

Suite("p_lib_lab", "ui.components", { realm = "client" }, function(t)
    local created = {}
    for _, name in ipairs(COMPONENTS) do
        local ok, panel = pcall(vgui.Create, name)
        t:Check("create " .. name, ok and IsValid(panel), panel)
        if ok and IsValid(panel) then created[#created + 1] = panel end
    end
    local toggle = vgui.Create("PLib.Toggle")
    local changed
    toggle.OnChange = function(_, v) changed = v end
    toggle:DoClick()
    t:Check("toggle", toggle:GetValue() == true and changed == true)
    local slider = vgui.Create("PLib.Slider")
    slider:SetRange(0, 10, 0.5)
    slider:SetValue(3.3)
    t:Near("slider snaps to its step", slider:GetValue(), 3.5)
    slider:SetValue(99)
    t:Near("slider clamps", slider:GetValue(), 10)
    for _, case in ipairs({ { 1, 0 }, { 5, 0 }, { 0.5, 1 }, { 0.1, 1 }, { 0.05, 2 }, { 0.01, 2 }, { 0.001, 3 } }) do
        slider:SetRange(0, 100, case[1])
        t:Equal("slider decimals for step " .. case[1], slider.decimals, case[2])
        local ok = pcall(string.format, "%." .. slider.decimals .. "f", 1)
        t:Check("slider format for step " .. case[1], ok)
    end
    local dropdown = vgui.Create("PLib.Dropdown")
    dropdown:SetOptions({ { value = 1, label = "one" }, { value = 2, label = "two" } })
    dropdown:SetValue(2, true)
    t:Check("dropdown", dropdown:GetValue() == 2 and dropdown:GetLabel() == "two")
    local list = vgui.Create("PLib.VirtualList")
    local items = {}
    for i = 1, 5000 do items[i] = i end
    list:SetItems(items)
    t:Equal("virtual list keeps no child per row", #list:GetChildren(), 0)
    local frame = UI.Frame("test")
    frame:Open()
    t:Check("frame registered on the escape stack", UI.TopFrame() == frame)
    frame:Remove()
    t:Check("frame removed from the stack", UI.TopFrame() ~= frame)
    for _, panel in ipairs(created) do if IsValid(panel) then panel:Remove() end end
    toggle:Remove()
    slider:Remove()
    dropdown:Remove()
    list:Remove()
end)

Suite("p_lib_lab", "ui.toasts", { realm = "client" }, function(t)
    local before = #UI.Toasts.list
    A.Notify("gallery.toast", { kind = "test" }, PLib.NOTIFY_SUCCESS)
    if PLib.Config.Get("p_lib.toasts") then
        t:Check("notification becomes a toast", #UI.Toasts.list == math.min(before + 1, UI.Toasts.max))
        t:Check("toast text translated", string.find(UI.Toasts.list[1].text, "test", 1, true) ~= nil)
    end
    UI.Toasts.Clear()
    t:Equal("cleared", #UI.Toasts.list, 0)
end)

Suite("p_lib_lab", "ui.hub", { realm = "client" }, function(t)
    local frame = UI.Hub.Open("prefs")
    t:Check("hub opens", IsValid(frame))
    t:Check("preference rows", next(frame.rows) ~= nil)
    t:Check("scale preference listed", frame.rows["p_lib_ui_scale"] ~= nil)
    local pages = UI.Hub.Pages()
    local labPage = false
    for _, page in ipairs(pages) do if page.id == "p_lib_lab" then labPage = true end end
    t:Equal("lab page follows the config privilege", labPage, PLib.Perm.Has(LocalPlayer(), "p_lib_lab.config"))
    local committed
    for _, key in ipairs(A.Config.Keys()) do
        local def = PLib.Config.defs[key]
        local ok, editor = pcall(UI.Hub.Editor, frame:GetBody(), def, PLib.Config.Get(key), function(v) committed = v end)
        t:Check("editor for " .. def.type, ok and IsValid(editor), editor)
    end
    local list = UI.Hub.Editor(frame:GetBody(), PLib.Config.defs["p_lib_lab.tags"], { "a" }, function(v) committed = v end)
    list:SetValue("[\"x\",\"y\"]")
    list:OnEnter()
    t:Equal("json editor commits a validated list", committed, { "x", "y" })
    committed = nil
    list:SetValue("[\"bad value!\"]")
    list:OnEnter()
    t:Check("invalid json value refused", committed == nil)
    frame:Remove()
end)

Suite("p_lib_lab", "ui.anim_derma", { realm = "client", timeout = 5 }, function(t)
    local target = { x = 0 }
    UI.Anim.To(target, "x", 10, 0.2)
    t:Check("animation running", UI.Anim.IsRunning(target, "x") or not UI.MotionEnabled())
    t:Wait(0.4)
    t:Equal("animation finished", target.x, 10)
    t:Check("derma restyle off by default", not UI.Derma.Active() or PLib.Config.Get("p_lib.restyleDerma"))
    t:Check("draw backend chosen", type(UI.Draw.UsesShaders()) == "boolean")
end)
