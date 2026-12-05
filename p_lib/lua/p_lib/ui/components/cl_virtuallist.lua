local UI = PLib.UI
local S, Draw, Theme, Fonts, Layout = UI.S, UI.Draw, UI.Theme, UI.Fonts, UI.Layout

local PANEL = {}

function PANEL:Init()
    self.items = {}
    self.rowHeight = 32
    self.scroll = 0
    self.target = 0
    self.emptyText = ""
    self:SetMouseInputEnabled(true)
end

function PANEL:SetItems(items)
    self.items = items or {}
    self.selected = nil
    self.target = Layout.ClampScroll(self.target, self:ContentHeight(), self:GetTall())
    self.scroll = self.target
end

function PANEL:GetItems()
    return self.items
end

function PANEL:SetRowHeight(px)
    self.rowHeight = px
end

function PANEL:RowHeight()
    return S(self.rowHeight)
end

function PANEL:SetRenderer(fn)
    self.renderer = fn
end

function PANEL:SetEmptyText(text)
    self.emptyText = text or ""
end

function PANEL:SetSelected(index)
    self.selected = index
end

function PANEL:GetSelected()
    return self.selected, self.items[self.selected or 0]
end

function PANEL:ContentHeight()
    return #self.items * self:RowHeight()
end

function PANEL:ScrollTo(index)
    local rh = self:RowHeight()
    self.target = Layout.ClampScroll((index - 1) * rh, self:ContentHeight(), self:GetTall())
end

function PANEL:OnMouseWheeled(delta)
    self.target = Layout.ClampScroll(self.target - delta * self:RowHeight() * 3, self:ContentHeight(), self:GetTall())
    return true
end

function PANEL:BarWidth()
    return S(6)
end

function PANEL:IndexAt(y)
    local index = math.floor((y + self.scroll) / self:RowHeight()) + 1
    if index >= 1 and index <= #self.items then return index end
end

function PANEL:OnMousePressed(code)
    local x, y = self:CursorPos()
    local w, h = self:GetSize()
    if code == MOUSE_LEFT and x >= w - self:BarWidth() * 2 and self:ContentHeight() > h then
        self.draggingBar = true
        self:MouseCapture(true)
        return
    end
    local index = self:IndexAt(y)
    if not index then return end
    if code == MOUSE_LEFT then
        self.selected = index
        if self.OnRowClick then self:OnRowClick(self.items[index], index) end
    elseif code == MOUSE_RIGHT and self.OnRowRightClick then
        self:OnRowRightClick(self.items[index], index)
    end
end

function PANEL:OnMouseReleased()
    if self.draggingBar then
        self.draggingBar = false
        self:MouseCapture(false)
    end
end

function PANEL:Think()
    local h = self:GetTall()
    if self.draggingBar then
        local _, y = self:CursorPos()
        local content = self:ContentHeight()
        self.target = Layout.ClampScroll((y / h) * content - h / 2, content, h)
        self.scroll = self.target
        return
    end
    if self.scroll ~= self.target then self.scroll = UI.Approach(self.scroll, self.target, 18) end
end

function PANEL:DefaultRenderer(item, _, x, y, w, h)
    Draw.Text(tostring(item), Fonts.Get("md"), x + S(10), y + h / 2, Theme.Color("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

function PANEL:Paint(w, h)
    if #self.items == 0 then
        Draw.Text(self.emptyText, Fonts.Get("md"), w / 2, h / 2, Theme.Color("textMuted"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        return
    end
    local rh = self:RowHeight()
    local first, last = Layout.VisibleRange(self.scroll, h, rh, #self.items)
    local _, my = self:CursorPos()
    local hoverIndex = self:IsHovered() and self:IndexAt(my) or nil
    local render = self.renderer or self.DefaultRenderer
    local rowWidth = w - self:BarWidth() - S(4)
    for i = first, last do
        local y = math.floor((i - 1) * rh - self.scroll)
        if i == self.selected then
            Draw.Box(0, y, rowWidth, rh, Theme.Color("surfaceActive"), S(4))
        elseif i == hoverIndex then
            Draw.Box(0, y, rowWidth, rh, Theme.Color("surfaceHover"), S(4))
        end
        render(self, self.items[i], i, 0, y, rowWidth, rh, i == hoverIndex, i == self.selected)
    end
    local offset, size = Layout.ScrollbarGrip(self.scroll, self:ContentHeight(), h, S(24))
    if offset then
        local bw = self:BarWidth()
        Draw.Box(w - bw, 0, bw, h, Theme.Color("surface"), math.floor(bw / 2))
        Draw.Box(w - bw, offset, bw, size, Theme.Color(self.draggingBar and "textMuted" or "surfaceActive"), math.floor(bw / 2))
    end
end

vgui.Register("PLib.VirtualList", PANEL, "Panel")
