local UI = PLib.UI
local S, Draw, Theme, Fonts, Layout = UI.S, UI.Draw, UI.Theme, UI.Fonts, UI.Layout

local STACK = {}

function STACK:Init()
    self.direction = "vertical"
    self.gap = 8
    self.sizes = {}
end

function STACK:SetDirection(direction)
    self.direction = direction == "horizontal" and "horizontal" or "vertical"
    self:InvalidateLayout()
end

function STACK:SetGap(px)
    self.gap = px
    self:InvalidateLayout()
end

function STACK:AddItem(panel, size, grow)
    panel:SetParent(self)
    self.sizes[panel] = { size = size, grow = grow }
    self:InvalidateLayout()
    return panel
end

function STACK:PerformLayout(w, h)
    local horizontal = self.direction == "horizontal"
    local children, items = {}, {}
    for _, child in ipairs(self:GetChildren()) do
        if child:IsVisible() then
            local spec = self.sizes[child] or {}
            children[#children + 1] = child
            items[#items + 1] = { size = spec.size and S(spec.size) or (horizontal and child:GetWide() or child:GetTall()), grow = spec.grow }
        end
    end
    local slots = Layout.Distribute(horizontal and w or h, items, S(self.gap))
    for i, child in ipairs(children) do
        local slot = slots[i]
        if horizontal then
            child:SetPos(slot.offset, 0)
            child:SetSize(slot.size, h)
        else
            child:SetPos(0, slot.offset)
            child:SetSize(w, slot.size)
        end
    end
end

vgui.Register("PLib.Stack", STACK, "Panel")

local CARD = {}

function CARD:Init()
    self.padding = 12
    self:DockPadding(S(12), S(12), S(12), S(12))
    UI.On("ScaleChanged", self, function(panel) panel:SetPadding(panel.padding) end)
end

function CARD:SetPadding(px)
    self.padding = px
    self:DockPadding(S(px), S(px), S(px), S(px))
end

function CARD:SetTitle(text)
    self.title = text
    local top = text and S(self.padding + 26) or S(self.padding)
    self:DockPadding(S(self.padding), top, S(self.padding), S(self.padding))
end

function CARD:Paint(w, h)
    Draw.Box(0, 0, w, h, Theme.Color("surface"), S(Theme.Get().radius))
    if self.title then
        Draw.Text(self.title, Fonts.Get("md", "semibold"), S(self.padding), S(self.padding), Theme.Color("text"))
    end
end

vgui.Register("PLib.Card", CARD, "Panel")

local SIDEBAR = {}

function SIDEBAR:Init()
    self.items = {}
    self:SetCursor("hand")
    UI.ScaledWide(self, 200)
end

function SIDEBAR:SetItems(items)
    self.items = items or {}
    if not self.active and self.items[1] then self.active = self.items[1].id end
end

function SIDEBAR:SetActive(id, silent)
    self.active = id
    if not silent and self.OnSelect then self:OnSelect(id) end
end

function SIDEBAR:GetActive() return self.active end

function SIDEBAR:RowHeight() return S(34) end

function SIDEBAR:ItemAt(y)
    local cursor = S(6)
    for _, item in ipairs(self.items) do
        local h = item.header and S(26) or self:RowHeight()
        if y >= cursor and y < cursor + h then return not item.header and item or nil end
        cursor = cursor + h
    end
end

function SIDEBAR:OnMousePressed(code)
    if code ~= MOUSE_LEFT then return end
    local _, y = self:CursorPos()
    local item = self:ItemAt(y)
    if item and not item.disabled then self:SetActive(item.id) end
end

function SIDEBAR:Paint(w, h)
    Draw.Box(0, 0, w, h, Theme.Color("surface"), S(Theme.Get().radius))
    local _, my = self:CursorPos()
    local hovered = self:IsHovered() and self:ItemAt(my) or nil
    local y = S(6)
    local font = Fonts.Get("md", "medium")
    for _, item in ipairs(self.items) do
        if item.header then
            Draw.Text(string.upper(item.label or ""), Fonts.Get("xs", "semibold"), S(14), y + S(13), Theme.Color("textMuted"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            y = y + S(26)
        else
            local rh = self:RowHeight()
            local isActive = item.id == self.active
            if isActive or item == hovered then
                Draw.Box(S(6), y, w - S(12), rh, Theme.Color(isActive and "surfaceActive" or "surfaceHover"), S(4))
            end
            if isActive then Draw.Box(S(6), y + S(8), S(3), rh - S(16), Theme.Color("primary"), S(1)) end
            local x = S(16)
            if item.icon then
                local size = S(18)
                Draw.Icon(item.icon, x, y + math.floor((rh - size) / 2), size, Theme.Color("text"))
                x = x + size + S(10)
            end
            Draw.Text(Draw.Ellipsis(item.label or item.id, font, w - x - S(28)), font, x, y + rh / 2, Theme.Color(item.disabled and "textMuted" or "text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            if item.badge then
                Draw.Text(tostring(item.badge), Fonts.Get("xs", "semibold"), w - S(14), y + rh / 2, Theme.Color("textMuted"), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
            y = y + rh
        end
    end
end

vgui.Register("PLib.Sidebar", SIDEBAR, "Panel")
