local UI = PLib.UI
local S, Draw, Theme, Fonts = UI.S, UI.Draw, UI.Theme, UI.Fonts

local KIND_TOKENS = { info = "info", primary = "primary", success = "success", warning = "warning", danger = "danger", neutral = "surfaceActive" }

local PROGRESS = {}

function PROGRESS:Init()
    self.fraction = 0
    self.shown = 0
    self.token = "primary"
    UI.ScaledTall(self, 10)
end

function PROGRESS:SetFraction(fraction)
    self.fraction = UI.Clamp(fraction or 0, 0, 1)
end

function PROGRESS:SetKind(kind)
    self.token = KIND_TOKENS[kind] or "primary"
end

function PROGRESS:SetLabel(text)
    self.label = text
end

function PROGRESS:Paint(w, h)
    self.shown = UI.Approach(self.shown, self.fraction, 10)
    local radius = math.floor(h / 2)
    Draw.Box(0, 0, w, h, Theme.Color("surface"), radius)
    if self.shown > 0 then Draw.Box(0, 0, math.max(h, math.floor(w * self.shown)), h, Theme.Color(self.token), radius) end
    if self.label and h >= S(16) then
        Draw.Text(self.label, Fonts.Get("xs", "semibold"), w / 2, h / 2, Theme.Color("textOnAccent"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

vgui.Register("PLib.Progress", PROGRESS, "Panel")

local SPINNER = {}

function SPINNER:Init()
    self:SetMouseInputEnabled(false)
end

function SPINNER:Paint(w, h)
    local size = math.min(w, h)
    local cx, cy = w / 2, h / 2
    local radius = size * 0.38
    local dot = math.max(2, math.floor(size * 0.08))
    local t = RealTime() * 8
    local color = Theme.Color("primary")
    for i = 0, 7 do
        local angle = i * math.pi / 4
        local alpha = ((i - t) % 8) / 8
        surface.SetAlphaMultiplier(0.2 + alpha * 0.8)
        Draw.Circle(cx + math.cos(angle) * radius, cy + math.sin(angle) * radius, dot, color)
    end
    surface.SetAlphaMultiplier(1)
end

vgui.Register("PLib.Spinner", SPINNER, "Panel")

local BADGE = {}

function BADGE:Init()
    self.text = ""
    self.token = "surfaceActive"
    self:SetMouseInputEnabled(false)
    UI.ScaledTall(self, 22)
end

function BADGE:SetText(text)
    self.text = text or ""
    self:SizeToText()
end

function BADGE:SetKind(kind)
    self.token = KIND_TOKENS[kind] or "surfaceActive"
end

function BADGE:SizeToText()
    self:SetWide(Draw.TextSize(self.text, Fonts.Get("xs", "semibold")) + S(16))
end

function BADGE:Paint(w, h)
    Draw.Box(0, 0, w, h, Theme.Color(self.token), math.floor(h / 2))
    Draw.Text(self.text, Fonts.Get("xs", "semibold"), w / 2, h / 2, Theme.Color(self.token == "surfaceActive" and "text" or "textOnAccent"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

vgui.Register("PLib.Badge", BADGE, "Panel")
