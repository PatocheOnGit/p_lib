local UI = PLib.UI
local S, Draw, Theme, Fonts, Layout = UI.S, UI.Draw, UI.Theme, UI.Fonts, UI.Layout

local MENU = {}

function MENU:Init()
    self.items = {}
    self:SetDrawOnTop(true)
end

function MENU:RowHeight()
    return S(30)
end

function MENU:SeparatorHeight()
    return S(9)
end

function MENU:Setup(items, x, y, root)
    self.items = items
    self.root = root or self
    local font = Fonts.Get("md")
    local width, height = S(160), S(8)
    for _, item in ipairs(items) do
        if item.separator then
            height = height + self:SeparatorHeight()
        else
            local textWidth = Draw.TextSize(item.label or "", font)
            width = math.max(width, textWidth + S(76))
            height = height + self:RowHeight()
        end
    end
    width = math.min(width, S(420))
    self:SetSize(width, height)
    self:SetPos(Layout.Fit(x, y, width, height, ScrW(), ScrH()))
end

function MENU:ItemAt(y)
    local cursor = S(4)
    for i, item in ipairs(self.items) do
        local h = item.separator and self:SeparatorHeight() or self:RowHeight()
        if y >= cursor and y < cursor + h then
            if item.separator then return nil end
            return i, cursor
        end
        cursor = cursor + h
    end
end

function MENU:OpenSubmenu(index, top)
    local item = self.items[index]
    if self.submenuIndex == index and IsValid(self.submenu) then return end
    if IsValid(self.submenu) then self.submenu:Remove() end
    self.submenuIndex = index
    if not item or not item.submenu or item.disabled then return end
    local sx, sy = self:LocalToScreen(self:GetWide() - S(4), top - S(4))
    self.submenu = vgui.Create("PLib.Menu", self:GetParent())
    self.submenu:Setup(item.submenu, sx, sy, self.root)
end

function MENU:Think()
    if not self:IsHovered() then return end
    local _, y = self:CursorPos()
    local index, top = self:ItemAt(y)
    if index and index ~= self.submenuIndex then self:OpenSubmenu(index, top) end
end

function MENU:OnMousePressed(code)
    if code ~= MOUSE_LEFT then return end
    local _, y = self:CursorPos()
    local item = self.items[self:ItemAt(y) or 0]
    if not item or item.disabled or item.submenu then return end
    self.root:CloseAll()
    if item.onClick then item.onClick() end
end

function MENU:CloseAll()
    if IsValid(self.catcher) then self.catcher:Remove() end
end

function MENU:Paint(w, h)
    Draw.Box(0, 0, w, h, Theme.Color("header"), S(6))
    Draw.Outline(0, 0, w, h, Theme.Color("border"))
    local font = Fonts.Get("md")
    local _, my = self:CursorPos()
    local hovered = self:IsHovered() and self:ItemAt(my) or nil
    local y = S(4)
    local icon = S(16)
    for i, item in ipairs(self.items) do
        if item.separator then
            Draw.Box(S(8), y + math.floor(self:SeparatorHeight() / 2), w - S(16), 1, Theme.Color("border"))
            y = y + self:SeparatorHeight()
        else
            local rh = self:RowHeight()
            if (i == hovered or i == self.submenuIndex and item.submenu) and not item.disabled then
                Draw.Box(S(4), y, w - S(8), rh, Theme.Color("surfaceHover"), S(4))
            end
            local color = Theme.Color(item.disabled and "textMuted" or (item.danger and "danger" or "text"))
            if item.icon then Draw.Icon(item.icon, S(12), y + math.floor((rh - icon) / 2), icon, color) end
            if item.checked then Draw.Icon("check", S(12), y + math.floor((rh - icon) / 2), icon, Theme.Color("success")) end
            Draw.Text(Draw.Ellipsis(item.label or "", font, w - S(64)), font, S(38), y + rh / 2, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            if item.submenu then Draw.Icon("chevron_right", w - S(26), y + math.floor((rh - icon) / 2), icon, Theme.Color("textMuted")) end
            y = y + rh
        end
    end
end

vgui.Register("PLib.Menu", MENU, "Panel")

function UI.Menu(items, x, y)
    if not x then x, y = gui.MousePos() end
    local catcher = vgui.Create("EditablePanel")
    catcher:SetSize(ScrW(), ScrH())
    catcher:MakePopup()
    catcher:SetKeyboardInputEnabled(false)
    catcher.Paint = nil
    catcher.OnMousePressed = function(self) self:Remove() end
    local menu = vgui.Create("PLib.Menu", catcher)
    menu.catcher = catcher
    menu:Setup(items, x, y)
    return menu
end
