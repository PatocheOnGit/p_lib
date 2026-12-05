local UI = PLib.UI
local S, Draw, Theme, Fonts = UI.S, UI.Draw, UI.Theme, UI.Fonts

local PANEL = {}

function PANEL:Init()
    self:SetText("")
    self:SetCursor("hand")
    self.value = false
    self.knob = 0
    self.label = ""
    self.trackColor = Color(0, 0, 0)
    UI.ScaledTall(self, 28)
end

function PANEL:SetLabel(text)
    self.label = text or ""
end

function PANEL:SetValue(value, silent)
    value = value == true
    if value == self.value then return end
    self.value = value
    if not silent and self.OnChange then self:OnChange(value) end
end

function PANEL:GetValue()
    return self.value
end

function PANEL:DoClick()
    self:SetValue(not self.value)
end

function PANEL:Paint(w, h)
    self.knob = UI.Approach(self.knob, self.value and 1 or 0, 16)
    local trackW, trackH = S(40), S(22)
    local y = math.floor((h - trackH) / 2)
    local color = UI.LerpColor(self.knob, Theme.Color("surfaceActive"), Theme.Color("success"), self.trackColor)
    Draw.Box(0, y, trackW, trackH, color, math.floor(trackH / 2))
    local knob = trackH - S(6)
    local kx = S(3) + math.floor((trackW - knob - S(6)) * self.knob)
    Draw.Circle(kx + knob / 2, y + trackH / 2, math.floor(knob / 2), Theme.Color("textOnAccent"))
    if self.label ~= "" then
        local font = Fonts.Get("md")
        Draw.Text(Draw.Ellipsis(self.label, font, w - trackW - S(10)), font, trackW + S(10), h / 2, Theme.Color(self:IsHovered() and "text" or "textMuted"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    return true
end

vgui.Register("PLib.Toggle", PANEL, "DButton")
