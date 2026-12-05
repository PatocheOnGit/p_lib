local UI = PLib.UI
local S, Draw, Theme = UI.S, UI.Draw, UI.Theme

local function styleBar(bar)
    bar:SetHideButtons(true)
    bar:SetWide(S(6))
    bar.Paint = function(_, w, h)
        Draw.Box(0, 0, w, h, Theme.Color("surface"), math.floor(w / 2))
    end
    bar.btnGrip.Paint = function(grip, w, h)
        local token = (grip:IsHovered() or grip.Depressed) and "textMuted" or "surfaceActive"
        Draw.Box(0, 0, w, h, Theme.Color(token), math.floor(w / 2))
    end
end

local PANEL = {}

function PANEL:Init()
    local bar = self:GetVBar()
    styleBar(bar)
    UI.On("ScaleChanged", self, function(panel)
        panel:GetVBar():SetWide(S(6))
        panel:InvalidateLayout(true)
    end)
end

vgui.Register("PLib.ScrollPanel", PANEL, "DScrollPanel")

UI.StyleScrollbar = styleBar
