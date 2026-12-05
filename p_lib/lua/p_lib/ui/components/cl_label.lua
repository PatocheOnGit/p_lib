local UI = PLib.UI
local S, Draw, Theme, Fonts = UI.S, UI.Draw, UI.Theme, UI.Fonts

local PANEL = {}

function PANEL:Init()
    self.text = ""
    self.size = "md"
    self.weight = "regular"
    self.colorToken = "text"
    self.alignX = TEXT_ALIGN_LEFT
    self:SetMouseInputEnabled(false)
end

function PANEL:SetText(text)
    self.text = text or ""
    if self.wrap then self:InvalidateLayout() end
end

function PANEL:GetText()
    return self.text
end

function PANEL:SetFont(size, weight)
    self.size = size or self.size
    self.weight = weight or self.weight
    self:InvalidateLayout()
end

function PANEL:SetColorToken(token)
    self.colorToken = token
end

function PANEL:SetAlign(alignX)
    self.alignX = alignX
end

function PANEL:SetWrap(wrap)
    self.wrap = wrap == true
    self:InvalidateLayout()
end

function PANEL:FontName()
    return Fonts.Get(self.size, self.weight)
end

function PANEL:SizeToText()
    local w, h = Draw.TextSize(self.text, self:FontName())
    self:SetSize(w, h)
end

function PANEL:PerformLayout(w)
    local font = self:FontName()
    local lineHeight = select(2, Draw.TextSize("Ag", font))
    self.lineHeight = lineHeight
    if self.wrap then
        self.lines = Draw.Wrap(self.text, font, math.max(w, S(20)))
        self:SetTall(#self.lines * lineHeight)
    elseif self:GetTall() < lineHeight then
        self:SetTall(lineHeight)
    end
end

function PANEL:Paint(w, h)
    local font = self:FontName()
    local color = Theme.Color(self.colorToken)
    local x = self.alignX == TEXT_ALIGN_CENTER and w / 2 or (self.alignX == TEXT_ALIGN_RIGHT and w or 0)
    if self.wrap and self.lines then
        for i, line in ipairs(self.lines) do
            Draw.Text(line, font, x, (i - 1) * self.lineHeight, color, self.alignX)
        end
        return
    end
    Draw.Text(Draw.Ellipsis(self.text, font, w), font, x, h / 2, color, self.alignX, TEXT_ALIGN_CENTER)
end

vgui.Register("PLib.Label", PANEL, "Panel")

function UI.Label(parent, text, size, weight)
    local label = vgui.Create("PLib.Label", parent)
    label:SetText(text)
    label:SetFont(size, weight)
    return label
end
