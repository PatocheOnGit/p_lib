local UI = PLib.UI
local S, Draw, Theme, Fonts = UI.S, UI.Draw, UI.Theme, UI.Fonts

local PANEL = {}

function PANEL:Init()
    self.options = {}
    self.placeholder = ""
end

function PANEL:SetOptions(options)
    self.options = options or {}
end

function PANEL:SetPlaceholder(text)
    self.placeholder = text or ""
end

function PANEL:SetValue(value, silent)
    self.value = value
    local option = self:Option(value)
    self:SetLabel(option and option.label or "")
    self:SetIcon(option and option.icon)
    if not silent and self.OnSelect then self:OnSelect(value) end
end

function PANEL:GetValue()
    return self.value
end

function PANEL:Option(value)
    for _, option in ipairs(self.options) do
        if option.value == value then return option end
    end
end

function PANEL:DoClick()
    local items = {}
    for _, option in ipairs(self.options) do
        items[#items + 1] = {
            label = option.label,
            icon = option.icon,
            checked = option.value == self.value and not option.icon,
            onClick = function()
                if IsValid(self) then self:SetValue(option.value) end
            end,
        }
    end
    local x, y = self:LocalToScreen(0, self:GetTall() + S(2))
    local menu = UI.Menu(items, x, y)
    menu:SetWide(math.max(menu:GetWide(), self:GetWide()))
    menu:SetPos(UI.Layout.Fit(x, y, menu:GetWide(), menu:GetTall(), ScrW(), ScrH()))
end

function PANEL:Paint(w, h)
    self:PaintBackground(w, h)
    local textColor = Theme.Color("text")
    local font = Fonts.Get(self.fontSize, "medium")
    local x = S(10)
    if self.icon then
        local size = S(16)
        Draw.Icon(self.icon, x, math.floor((h - size) / 2), size, textColor)
        x = x + size + S(8)
    end
    local label = self.label ~= "" and self.label or self.placeholder
    Draw.Text(Draw.Ellipsis(label, font, w - x - S(30)), font, x, h / 2, Theme.Color(self.label ~= "" and "text" or "textMuted"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    local chevron = S(14)
    Draw.Icon("chevron_down", w - chevron - S(10), math.floor((h - chevron) / 2), chevron, Theme.Color("textMuted"))
    return true
end

vgui.Register("PLib.Dropdown", PANEL, "PLib.Button")
