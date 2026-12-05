local UI = PLib.UI
local S, Draw, Theme, Fonts, Layout = UI.S, UI.Draw, UI.Theme, UI.Fonts, UI.Layout

UI.frames = UI.frames or {}

function UI.TopFrame()
    local frames = UI.frames
    for i = #frames, 1, -1 do
        if IsValid(frames[i]) then return frames[i] end
        table.remove(frames, i)
    end
end

local PANEL = {}

function PANEL:Init()
    self.title = ""
    self.padding = 12
    self.spec = { w = 0.4, h = 0.5, minW = 360, minH = 240, maxW = 1200, maxH = 900 }
    self.actions = {}
    self.body = vgui.Create("EditablePanel", self)
    self:AddHeaderAction("close", PLib.L("ui.close"), function() self:Close() end)
    self:SetAlpha(0)
    UI.frames[#UI.frames + 1] = self
    UI.On("ScaleChanged", self, function(frame)
        frame:ApplySize()
        frame:InvalidateLayout(true)
    end)
end

function PANEL:SetTitle(text)
    self.title = text or ""
end

function PANEL:SetIcon(name)
    self.icon = name
end

function PANEL:SetPadding(px)
    self.padding = px
    self:InvalidateLayout()
end

function PANEL:GetBody()
    return self.body
end

function PANEL:SetSizeSpec(spec)
    for k, v in pairs(spec) do self.spec[k] = v end
    self:ApplySize()
end

function PANEL:SetRememberKey(key)
    self.rememberKey = "p_lib.frame." .. key
end

function PANEL:HeaderHeight()
    return S(40)
end

function PANEL:AddHeaderAction(icon, tooltip, fn, variant)
    local button = vgui.Create("PLib.IconButton", self)
    button:SetIcon(icon)
    button:SetVariant(variant or "ghost")
    button.DoClick = fn
    if tooltip then UI.SetTooltip(button, tooltip) end
    self.actions[#self.actions + 1] = button
    self:InvalidateLayout()
    return button
end

function PANEL:ApplySize()
    local w, h = Layout.FrameSize(ScrW(), ScrH(), self.spec, UI.scale)
    self:SetSize(w, h)
    local key = self.rememberKey
    local fx = key and cookie.GetNumber(key .. ".x")
    local fy = key and cookie.GetNumber(key .. ".y")
    if fx and fy then
        self:SetPos(Layout.Fit(fx * ScrW(), fy * ScrH(), w, h, ScrW(), ScrH(), 0))
    else
        self:Center()
    end
end

function PANEL:Open()
    self:ApplySize()
    self:MakePopup()
    self:AlphaTo(255, 0.12)
    return self
end

function PANEL:Close()
    if self.closing then return end
    self.closing = true
    UI.HideTooltip()
    self:AlphaTo(0, 0.1, 0, function()
        if IsValid(self) then self:Remove() end
    end)
end

function PANEL:OnRemove()
    for i, frame in ipairs(UI.frames) do
        if frame == self then
            table.remove(UI.frames, i)
            break
        end
    end
    if self.OnClose then self:OnClose() end
end

function PANEL:PerformLayout(w, h)
    local header = self:HeaderHeight()
    local size = header - S(14)
    local x = w - S(8) - size
    for _, button in ipairs(self.actions) do
        button:SetSize(size, size)
        button:SetPos(x, math.floor((header - size) / 2))
        x = x - size - S(4)
    end
    self.titleRoom = x - S(8)
    local pad = S(self.padding)
    self.body:SetPos(0, header)
    self.body:SetSize(w, h - header)
    self.body:DockPadding(pad, pad, pad, pad)
end

function PANEL:OnMousePressed(code)
    if code ~= MOUSE_LEFT then return end
    local _, y = self:CursorPos()
    if y > self:HeaderHeight() then return end
    self.dragging = { gui.MouseX() - self.x, gui.MouseY() - self.y }
    self:MouseCapture(true)
end

function PANEL:OnMouseReleased()
    if not self.dragging then return end
    self.dragging = nil
    self:MouseCapture(false)
    if self.rememberKey then
        cookie.Set(self.rememberKey .. ".x", self.x / ScrW())
        cookie.Set(self.rememberKey .. ".y", self.y / ScrH())
    end
end

function PANEL:Think()
    if self.dragging then
        local x = math.Clamp(gui.MouseX() - self.dragging[1], 0, ScrW() - self:GetWide())
        local y = math.Clamp(gui.MouseY() - self.dragging[2], 0, ScrH() - self:GetTall())
        self:SetPos(x, y)
    end
    if UI.TopFrame() == self and input.IsKeyDown(KEY_ESCAPE) and gui.IsGameUIVisible() then
        gui.HideGameUI()
        self:Close()
    end
end

function PANEL:Paint(w, h)
    local radius = S(Theme.Get().radius)
    local header = self:HeaderHeight()
    Draw.Shadow(0, 0, w, h, radius, S(14), S(20))
    Draw.Blur(self, 4, radius)
    Draw.Box(0, 0, w, h, Theme.Color("bg"), radius)
    Draw.BoxEx(0, 0, w, header, Theme.Color("header"), radius, true, true, false, false)
    local x = S(14)
    if self.icon then
        local size = S(20)
        Draw.Icon(self.icon, x, math.floor((header - size) / 2), size)
        x = x + size + S(10)
    end
    local font = Fonts.Get("lg", "semibold")
    Draw.Text(Draw.Ellipsis(self.title, font, math.max(0, (self.titleRoom or w) - x)), font, x, header / 2, Theme.Color("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

vgui.Register("PLib.Frame", PANEL, "EditablePanel")

function UI.Frame(title, spec)
    local frame = vgui.Create("PLib.Frame")
    frame:SetTitle(title)
    if spec then frame:SetSizeSpec(spec) end
    return frame
end
