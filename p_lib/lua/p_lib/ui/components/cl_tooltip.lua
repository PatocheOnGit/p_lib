local UI = PLib.UI
local S, Draw, Theme, Fonts = UI.S, UI.Draw, UI.Theme, UI.Fonts

local DELAY = 0.35
local TIMER = "PLib.UI.Tooltip"

local current

local PANEL = {}

function PANEL:Init()
    self:SetDrawOnTop(true)
    self:SetMouseInputEnabled(false)
    self:SetKeyboardInputEnabled(false)
    self.text = ""
end

function PANEL:Setup(owner, text)
    self.owner = owner
    self.text = text
    local font = Fonts.Get("sm")
    local maxWidth = S(320)
    self.lines = Draw.Wrap(text, font, maxWidth)
    local width = 0
    for _, line in ipairs(self.lines) do
        width = math.max(width, (Draw.TextSize(line, font)))
    end
    local lineHeight = select(2, Draw.TextSize("Ag", font))
    self.lineHeight = lineHeight
    self:SetSize(width + S(16), #self.lines * lineHeight + S(10))
    local mx, my = gui.MousePos()
    self:SetPos(UI.Layout.Fit(mx + S(14), my + S(18), self:GetWide(), self:GetTall(), ScrW(), ScrH()))
end

function PANEL:Think()
    if not IsValid(self.owner) or not self.owner:IsVisible() or not self.owner:IsHovered() then self:Remove() end
end

function PANEL:Paint(w, h)
    Draw.Box(0, 0, w, h, Theme.Color("header"), S(4))
    Draw.Outline(0, 0, w, h, Theme.Color("border"))
    local font = Fonts.Get("sm")
    for i, line in ipairs(self.lines) do
        Draw.Text(line, font, S(8), S(5) + (i - 1) * self.lineHeight, Theme.Color("text"))
    end
end

vgui.Register("PLib.Tooltip", PANEL, "DPanel")

local function hide()
    timer.Remove(TIMER)
    if IsValid(current) then current:Remove() end
    current = nil
end

local function schedule(panel)
    hide()
    timer.Create(TIMER, DELAY, 1, function()
        if not IsValid(panel) or not panel:IsHovered() or not panel.plibTooltip then return end
        current = vgui.Create("PLib.Tooltip")
        current:Setup(panel, panel.plibTooltip)
    end)
end

function UI.SetTooltip(panel, text)
    panel.plibTooltip = text
    if panel.plibTooltipHooked then return end
    panel.plibTooltipHooked = true
    local entered, exited = panel.OnCursorEntered, panel.OnCursorExited
    panel.OnCursorEntered = function(self, ...)
        schedule(self)
        if entered then return entered(self, ...) end
    end
    panel.OnCursorExited = function(self, ...)
        hide()
        if exited then return exited(self, ...) end
    end
end

UI.HideTooltip = hide
