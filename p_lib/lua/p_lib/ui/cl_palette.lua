local UI = PLib.UI
local S, Draw, Theme, Fonts = UI.S, UI.Draw, UI.Theme, UI.Fonts
local Text, Commands, Perm, I18n = PLib.Text, PLib.Commands, PLib.Perm, PLib.I18n

local Palette = UI.Palette or { entries = {}, order = {} }
UI.Palette = Palette

local MAX_ROWS = 9
local ROW = 40


function Palette.Register(id, entry)
    assert(type(id) == "string" and type(entry) == "table" and type(entry.run) == "function", "Palette.Register(id, {label, run})")
    if not Palette.entries[id] then Palette.order[#Palette.order + 1] = id end
    entry.id = id
    Palette.entries[id] = entry
end

local function resolve(value)
    if type(value) == "function" then return value() end
    return value
end

local function commandEntries(out)
    for _, command in ipairs(PLib.Util.SortedKeys(Commands.roots)) do
        local r = Commands.roots[command]
        for _, sub in ipairs(r.order) do
            local spec = r.subs[sub]
            local runnable = sub ~= "help" and spec and not spec.hidden
            for _, arg in ipairs(spec and spec.args or {}) do
                if not arg.optional then runnable = false end
            end
            if runnable and (not spec.privilege or Perm.Has(LocalPlayer(), spec.privilege)) then
                local hint = spec.help and I18n.T(r.ns, spec.help) or ""
                out[#out + 1] = {
                    id = "command:" .. command .. " " .. sub,
                    label = command .. " " .. sub,
                    hint = hint ~= r.ns .. "." .. tostring(spec.help) and hint or "",
                    icon = "chat",
                    keywords = "",
                    run = function() RunConsoleCommand(command, sub) end,
                }
            end
        end
    end
end

function Palette.Entries()
    local out = {}
    for _, id in ipairs(Palette.order) do
        local entry = Palette.entries[id]
        if not entry.visible or entry.visible() then
            out[#out + 1] = { id = id, label = resolve(entry.label) or id, hint = resolve(entry.hint) or "", icon = entry.icon or "star", keywords = entry.keywords or "", run = entry.run }
        end
    end
    commandEntries(out)
    return out
end

function Palette.Search(query, entries, limit)
    entries = entries or Palette.Entries()
    if query == "" then
        local out = {}
        for i = 1, math.min(limit or #entries, #entries) do out[i] = entries[i] end
        return out
    end
    return Text.FuzzySearch(query, entries, function(e) return e.label .. " " .. e.hint .. " " .. e.keywords end, limit)
end

function Palette.Open()
    if IsValid(Palette.panel) then return Palette.panel:Remove() end
    local entries = Palette.Entries()
    local backdrop = vgui.Create("EditablePanel")
    Palette.panel = backdrop
    backdrop:SetSize(ScrW(), ScrH())
    backdrop:MakePopup()
    backdrop:SetAlpha(0)
    backdrop:AlphaTo(255, UI.MotionEnabled() and 0.08 or 0)
    backdrop.Paint = function(_, w, h) Draw.Box(0, 0, w, h, Theme.Color("overlay")) end
    backdrop.OnMousePressed = function(self) self:Remove() end

    local box = vgui.Create("EditablePanel", backdrop)
    local width = math.min(S(640), ScrW() - S(40))
    box:SetWide(width)
    box:SetPos((ScrW() - width) / 2, ScrH() * 0.18)
    box:DockPadding(S(10), S(10), S(10), S(10))
    box.Paint = function(_, w, h)
        Draw.Shadow(0, 0, w, h, S(Theme.Get().radius), S(14), S(20))
        Draw.Box(0, 0, w, h, Theme.Color("bg"), S(Theme.Get().radius))
    end

    local entry = vgui.Create("PLib.TextEntry", box)
    entry:Dock(TOP)
    entry:SetPlaceholder(PLib.L("ui.palette_placeholder"))
    entry:SetMaxLength(64)

    local list = vgui.Create("Panel", box)
    list:Dock(TOP)
    list:DockMargin(0, S(8), 0, 0)
    local shown, selected = {}, 1

    local function refresh()
        shown = Palette.Search(entry:GetValue(), entries, MAX_ROWS)
        selected = math.Clamp(selected, 1, math.max(1, #shown))
        list:SetTall(math.max(1, #shown) * S(ROW))
        box:SizeToChildren(false, true)
        box:SetTall(box:GetTall() + S(10))
    end

    local function run(index)
        local entry = shown[index]
        if not entry then return end
        backdrop:Remove()
        PLib.Util.Protect("palette entry " .. entry.id, entry.run)
    end

    list.Paint = function(self, w)
        if #shown == 0 then
            Draw.Text(PLib.L("hub.empty"), Fonts.Get("md"), w / 2, S(ROW) / 2, Theme.Color("textMuted"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            return
        end
        local hovered = self:IsHovered() and math.floor(select(2, self:CursorPos()) / S(ROW)) + 1
        for i, entry in ipairs(shown) do
            local y = (i - 1) * S(ROW)
            if i == selected or i == hovered then Draw.Box(0, y, w, S(ROW), Theme.Color(i == selected and "surfaceActive" or "surfaceHover"), S(4)) end
            Draw.Icon(entry.icon, S(10), y + (S(ROW) - S(20)) / 2, S(20))
            Draw.Text(entry.label, Fonts.Get("md", "medium"), S(40), y + S(ROW) / 2, Theme.Color("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            if entry.hint ~= "" then
                local labelW = Draw.TextSize(entry.label, Fonts.Get("md", "medium"))
                local font = Fonts.Get("sm")
                Draw.Text(Draw.Ellipsis(entry.hint, font, w - labelW - S(60)), font, S(52) + labelW, y + S(ROW) / 2, Theme.Color("textMuted"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end
    end
    list.OnMousePressed = function(self)
        run(math.floor(select(2, self:CursorPos()) / S(ROW)) + 1)
    end

    entry.OnValueChanged = function()
        selected = 1
        refresh()
    end
    entry.OnKeyCodeTyped = function(self, code)
        if code == KEY_DOWN then selected = math.min(#shown, selected + 1)
        elseif code == KEY_UP then selected = math.max(1, selected - 1)
        elseif code == KEY_ENTER or code == KEY_PAD_ENTER then run(selected)
        elseif code == KEY_ESCAPE then backdrop:Remove()
        end
    end
    backdrop.Think = function(self)
        if entry:IsValid() and not entry:HasFocus() and not self:IsHovered() then entry:RequestFocus() end
        if input.IsKeyDown(KEY_ESCAPE) and gui.IsGameUIVisible() then
            gui.HideGameUI()
            self:Remove()
        end
    end
    -- Opened from the console: close the console so the palette is visible and usable.
    if gui.IsGameUIVisible() then gui.HideGameUI() end
    refresh()
    entry:RequestFocus()
    return backdrop
end

Palette.Register("p_lib.settings", {
    label = function() return PLib.L("hub.title") end,
    hint = function() return PLib.L("commands.help.menu") end,
    icon = "settings",
    keywords = "settings config hub",
    run = function() if UI.Hub then UI.Hub.Open() end end,
})

hook.Add("PlayerButtonDown", "PLib.Palette", function(ply, button)
    local key = PLib.Prefs.Get("p_lib_palette_key")
    if key ~= 0 and button == key and ply == LocalPlayer() and IsFirstTimePredicted() and not vgui.GetKeyboardFocus() then Palette.Open() end
end)
