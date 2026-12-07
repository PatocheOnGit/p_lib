local UI = PLib.UI
local S, Draw, Theme, Fonts = UI.S, UI.Draw, UI.Theme, UI.Fonts
local Util = PLib.Util

local PANEL = {}

function PANEL:Init()
    self:SetFont(Fonts.Get("md"))
    self:SetUpdateOnType(true)
    self:SetDrawLanguageID(false)
    self.placeholder = ""
    self.valid = true
    UI.ScaledTall(self, 34)
end

function PANEL:SetPlaceholder(text)
    self.placeholder = text or ""
end

function PANEL:SetLeadingIcon(name)
    self.leadingIcon = name
    self:SetTextInset(name and S(30) or S(3), 0)
end

function PANEL:SetMaxLength(chars)
    self.maxLength = chars
end

function PANEL:SetCounter(enabled)
    self.counter = enabled == true
end

function PANEL:SetValidator(fn)
    self.validator = fn
    self.valid = not fn or fn(self:GetValue()) == true
end

function PANEL:IsValidValue()
    return self.valid
end

function PANEL:Length()
    return Util.Utf8Length(self:GetValue()) or #self:GetValue()
end

function PANEL:AllowInput()
    if self.maxLength and self:Length() >= self.maxLength then return true end
end

function PANEL:OnChange()
    local value = self:GetValue()
    if self.maxLength and self:Length() > self.maxLength then
        value = Util.Utf8Truncate(value, self.maxLength)
        self:SetText(value)
        self:SetCaretPos(#value)
    end
    self.valid = not self.validator or self.validator(value) == true
    if self.OnValueChanged then self:OnValueChanged(value) end
end

function PANEL:Paint(w, h)
    local radius = S(Theme.Get().radius)
    Draw.Box(0, 0, w, h, Theme.Color("surface"), radius)
    local border = (not self.valid and Theme.Color("danger")) or (self:HasFocus() and Theme.Color("focus")) or Theme.Color("border")
    Draw.Outline(0, 0, w, h, border, self:HasFocus() and 2 or 1)
    local textX = S(6)
    if self.leadingIcon then
        local size = S(16)
        Draw.Icon(self.leadingIcon, S(9), math.floor((h - size) / 2), size, Theme.Color("textMuted"))
        textX = S(30)
    end
    if self:GetValue() == "" and not self:HasFocus() then
        Draw.Text(self.placeholder, Fonts.Get("md"), textX, h / 2, Theme.Color("textMuted"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    self:DrawTextEntryText(Theme.Color("text"), Theme.Color("primary"), Theme.Color("text"))
    if self.counter and self.maxLength then
        local text = self:Length() .. "/" .. self.maxLength
        Draw.Text(text, Fonts.Get("xs"), w - S(8), h / 2, Theme.Color(self:Length() >= self.maxLength and "warning" or "textMuted"), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
end

vgui.Register("PLib.TextEntry", PANEL, "DTextEntry")
