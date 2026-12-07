local UI = PLib.UI
local S, Draw, Theme, Fonts = UI.S, UI.Draw, UI.Theme, UI.Fonts

local CHECK = {}

function CHECK:Init()
    self:SetText("")
    self:SetCursor("hand")
    self.value = false
    self.mix = 0
    self.label = ""
    self.boxColor = Color(0, 0, 0)
    UI.ScaledTall(self, 26)
end

function CHECK:SetLabel(text) self.label = text or "" end

function CHECK:SetValue(value, silent)
    value = value == true
    if value == self.value then return end
    self.value = value
    if not silent and self.OnChange then self:OnChange(value) end
end

function CHECK:GetValue() return self.value end
function CHECK:DoClick() self:SetValue(not self.value) end

function CHECK:Paint(w, h)
    self.mix = UI.Approach(self.mix, self.value and 1 or 0, 18)
    local size = S(18)
    local y = math.floor((h - size) / 2)
    Draw.Box(0, y, size, size, UI.LerpColor(self.mix, Theme.Color("surfaceActive"), Theme.Color("primary"), self.boxColor), S(4))
    if self.mix > 0.5 then Draw.Icon("check", S(2), y + S(2), size - S(4), Theme.Color("textOnAccent")) end
    if self.label ~= "" then
        local font = Fonts.Get("md")
        Draw.Text(Draw.Ellipsis(self.label, font, w - size - S(10)), font, size + S(10), h / 2, Theme.Color(self:IsHovered() and "text" or "textMuted"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    return true
end

vgui.Register("PLib.Checkbox", CHECK, "DButton")

local SLIDER = {}

-- Decimals shown for a step: 1 -> 0, 0.5 -> 1, 0.05 -> 2. Never negative, never -0 (string.format rejects "%.-0f").
local function decimalsFor(step)
    if not step or step <= 0 or step >= 1 then return 0 end
    return math.min(6, math.ceil(-math.log10(step) - 1e-9)) + 0
end

SLIDER.DecimalsFor = decimalsFor

function SLIDER:Init()
    self.min, self.max, self.step = 0, 1, 0.01
    self.value = 0
    self.decimals = 2
    self:SetCursor("hand")
    UI.ScaledTall(self, 28)
end

function SLIDER:SetRange(minValue, maxValue, step)
    self.min, self.max, self.step = minValue, maxValue, step or self.step
    self.decimals = decimalsFor(self.step)
    self:SetValue(self.value, true)
end

function SLIDER:SetFormat(fn)
    self.format = fn
end

function SLIDER:SetValue(value, silent)
    value = PLib.Math.RoundTo(UI.Clamp(tonumber(value) or self.min, self.min, self.max), self.step)
    if value == self.value then return end
    self.value = value
    if not silent and self.OnChange then self:OnChange(value) end
end

function SLIDER:GetValue() return self.value end

function SLIDER:TrackWidth(w)
    return w - S(56)
end

function SLIDER:UpdateFromCursor()
    local x = self:CursorPos()
    local track = self:TrackWidth(self:GetWide())
    local fraction = UI.Clamp((x - S(8)) / math.max(1, track - S(16)), 0, 1)
    self:SetValue(self.min + (self.max - self.min) * fraction)
end

function SLIDER:OnMousePressed(code)
    if code ~= MOUSE_LEFT then return end
    self.dragging = true
    self:MouseCapture(true)
    self:UpdateFromCursor()
end

function SLIDER:OnMouseReleased()
    self.dragging = false
    self:MouseCapture(false)
    if self.OnRelease then self:OnRelease(self.value) end
end

function SLIDER:Think()
    if self.dragging then self:UpdateFromCursor() end
end

function SLIDER:OnMouseWheeled(delta)
    self:SetValue(self.value + delta * self.step)
    return true
end

function SLIDER:Paint(w, h)
    local track = self:TrackWidth(w)
    local barH = S(6)
    local y = math.floor((h - barH) / 2)
    local fraction = self.max > self.min and (self.value - self.min) / (self.max - self.min) or 0
    local inner = track - S(16)
    Draw.Box(S(8), y, inner, barH, Theme.Color("surfaceActive"), math.floor(barH / 2))
    Draw.Box(S(8), y, math.max(barH, math.floor(inner * fraction)), barH, Theme.Color("primary"), math.floor(barH / 2))
    local knob = S(8)
    Draw.Circle(S(8) + inner * fraction, h / 2, knob, Theme.Color((self.dragging or self:IsHovered()) and "primaryHover" or "text"))
    local text = self.format and self.format(self.value) or string.format("%." .. self.decimals .. "f", self.value)
    Draw.Text(text, Fonts.Get("sm", "semibold"), w, h / 2, Theme.Color("textMuted"), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
end

vgui.Register("PLib.Slider", SLIDER, "Panel")
