local UI = PLib.UI
local S, Draw, Theme, Fonts = UI.S, UI.Draw, UI.Theme, UI.Fonts

local VARIANTS = {
    primary = { "primary", "primaryHover", "textOnAccent" },
    success = { "success", "successHover", "textOnAccent" },
    warning = { "warning", "warningHover", "textOnAccent" },
    danger = { "danger", "dangerHover", "textOnAccent" },
    subtle = { "surface", "surfaceHover", "text" },
    ghost = { "transparent", "surfaceHover", "text" },
}

UI.ButtonVariants = VARIANTS

local PANEL = {}

function PANEL:Init()
    self:SetText("")
    self:SetCursor("hand")
    self.label = ""
    self.variant = "subtle"
    self.fontSize = "md"
    self.hover = 0
    self.bgColor = Color(0, 0, 0)
    UI.ScaledTall(self, 32)
end

function PANEL:SetLabel(text)
    self.label = text or ""
end

function PANEL:GetLabel()
    return self.label
end

function PANEL:SetIcon(name)
    self.icon = name
end

function PANEL:SetVariant(variant)
    self.variant = VARIANTS[variant] and variant or "subtle"
end

function PANEL:SetFontSize(size)
    self.fontSize = size
end

function PANEL:SetLoading(loading)
    self.loading = loading == true
    self:SetEnabled(not self.loading)
end

function PANEL:ContentWidth()
    local width = 0
    if self.icon then width = width + S(18) end
    if self.label ~= "" then
        if self.icon then width = width + S(8) end
        width = width + Draw.TextSize(self.label, Fonts.Get(self.fontSize, "semibold"))
    end
    return width
end

function PANEL:SizeToContentsX(padding)
    self:SetWide(self:ContentWidth() + S(padding or 16) * 2)
end

function PANEL:PaintBackground(w, h)
    local spec = VARIANTS[self.variant]
    local target = (self:IsHovered() and self:IsEnabled()) and 1 or 0
    self.hover = UI.Approach(self.hover, target, 14)
    local color = self:IsDown() and Theme.Color(spec[2]) or UI.LerpColor(self.hover, Theme.Color(spec[1]), Theme.Color(spec[2]), self.bgColor)
    Draw.Box(0, 0, w, h, color, S(Theme.Get().radius))
end

function PANEL:PaintSpinner(w, h, color)
    local t = RealTime() * 6
    local r = math.max(2, math.floor(h * 0.08))
    for i = 0, 2 do
        local offset = math.sin(t + i * 0.9) * r
        Draw.Circle(w / 2 + (i - 1) * r * 3, h / 2 + offset, r, color)
    end
end

function PANEL:Paint(w, h)
    local enabled = self:IsEnabled()
    if not enabled then surface.SetAlphaMultiplier(0.5) end
    self:PaintBackground(w, h)
    local textColor = Theme.Color(VARIANTS[self.variant][3])
    if self.loading then
        self:PaintSpinner(w, h, textColor)
    else
        local iconSize = math.min(S(18), h - S(8))
        local content = self:ContentWidth()
        local x = math.floor((w - content) / 2)
        if self.icon then
            Draw.Icon(self.icon, x, math.floor((h - iconSize) / 2), iconSize, textColor)
            x = x + iconSize + S(8)
        end
        if self.label ~= "" then
            local font = Fonts.Get(self.fontSize, "semibold")
            local room = w - x - S(8)
            Draw.Text(Draw.Ellipsis(self.label, font, room), font, x, h / 2, textColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end
    if not enabled then surface.SetAlphaMultiplier(1) end
    return true
end

vgui.Register("PLib.Button", PANEL, "DButton")

local ICON = {}

function ICON:Init()
    self.variant = "ghost"
end

function ICON:PerformLayout(w, h)
    if w ~= h then self:SetWide(h) end
end

function ICON:Paint(w, h)
    self:PaintBackground(w, h)
    local size = math.floor(h * 0.6)
    Draw.Icon(self.icon or "more", math.floor((w - size) / 2), math.floor((h - size) / 2), size, Theme.Color(VARIANTS[self.variant][3]))
    return true
end

vgui.Register("PLib.IconButton", ICON, "PLib.Button")
