local UI = PLib.UI
local S, Draw, Theme, Fonts = UI.S, UI.Draw, UI.Theme, UI.Fonts

local PANEL = {}

function PANEL:Init()
    self.tabs = {}
    self.strip = vgui.Create("Panel", self)
    self.strip:Dock(TOP)
    self.strip.Paint = function(_, w, h)
        Draw.Box(0, h - 1, w, 1, Theme.Color("border"))
    end
    UI.ScaledTall(self.strip, 38)
    self.content = vgui.Create("Panel", self)
    self.content:Dock(FILL)
    self.content:DockMargin(0, S(10), 0, 0)
    UI.On("ScaleChanged", self, function(panel)
        panel.content:DockMargin(0, S(10), 0, 0)
        for _, tab in ipairs(panel.tabs) do
            tab.button:DockMargin(0, 0, S(4), S(4))
            tab.button:SizeToContentsX(14)
        end
    end)
end

function PANEL:AddTab(id, label, icon, builder)
    local button = vgui.Create("PLib.Button", self.strip)
    button:SetVariant("ghost")
    button:SetLabel(label)
    button:SetIcon(icon)
    button:Dock(LEFT)
    button:DockMargin(0, 0, S(4), S(4))
    button:SizeToContentsX(14)
    button.DoClick = function() self:SetActive(id) end
    local paint = button.Paint
    button.Paint = function(btn, w, h)
        paint(btn, w, h)
        if self.active == id then Draw.Box(S(6), h - S(3), w - S(12), S(3), Theme.Color("primary"), S(1)) end
        return true
    end
    self.tabs[#self.tabs + 1] = { id = id, button = button, builder = builder }
    if not self.active then self:SetActive(id) end
    return button
end

function PANEL:SetActive(id)
    for _, tab in ipairs(self.tabs) do
        if tab.id == id then
            if not IsValid(tab.panel) then
                tab.panel = vgui.Create("Panel", self.content)
                tab.panel:Dock(FILL)
                tab.builder(tab.panel)
            end
            tab.panel:SetVisible(true)
        elseif IsValid(tab.panel) then
            tab.panel:SetVisible(false)
        end
    end
    local changed = self.active ~= id
    self.active = id
    if changed and self.OnTabChanged then self:OnTabChanged(id) end
end

function PANEL:GetActive()
    return self.active
end

vgui.Register("PLib.Tabs", PANEL, "Panel")
