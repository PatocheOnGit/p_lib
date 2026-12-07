local UI = PLib.UI
local S, Draw, Theme, Fonts = UI.S, UI.Draw, UI.Theme, UI.Fonts

local function columnWidths(columns, total)
    local sum = 0
    for _, column in ipairs(columns) do sum = sum + (column.ratio or 1) end
    local widths, used = {}, 0
    for i, column in ipairs(columns) do
        widths[i] = i == #columns and (total - used) or math.floor(total * (column.ratio or 1) / sum)
        used = used + widths[i]
    end
    return widths
end

UI.ColumnWidths = columnWidths

local PANEL = {}

function PANEL:Init()
    self.columns = {}
    self.header = vgui.Create("Panel", self)
    self.header:Dock(TOP)
    UI.ScaledTall(self.header, 30)
    self.header.Paint = function(_, w, h) self:PaintHeader(w, h) end
    self.header.OnMousePressed = function(_, code) self:HeaderClicked(code) end
    self.header:SetCursor("hand")
    self.list = vgui.Create("PLib.VirtualList", self)
    self.list:Dock(FILL)
    self.list:SetRenderer(function(_, row, index, x, y, w, h, hovered, selected) self:PaintRow(row, index, x, y, w, h, hovered, selected) end)
    self.list.OnRowClick = function(_, row, index) if self.OnRowClick then self:OnRowClick(row, index) end end
    self.list.OnRowRightClick = function(_, row, index) if self.OnRowRightClick then self:OnRowRightClick(row, index) end end
end

function PANEL:SetColumns(columns)
    self.columns = columns
end

function PANEL:SetRows(rows)
    self.list:SetItems(rows)
end

function PANEL:SetEmptyText(text)
    self.list:SetEmptyText(text)
end

function PANEL:SetSort(key, direction)
    self.sortKey, self.sortDirection = key, direction
end

function PANEL:VisibleColumns(width)
    local visible = {}
    for _, column in ipairs(self.columns) do
        if not column.minWidth or width >= S(column.minWidth) then visible[#visible + 1] = column end
    end
    return visible
end

function PANEL:Widths(width)
    width = width or (self:GetWide() - S(10))
    local columns = self:VisibleColumns(width)
    return columnWidths(columns, width), columns
end

function PANEL:HeaderClicked(code)
    if code ~= MOUSE_LEFT then return end
    local x = self.header:CursorPos()
    local widths, columns = self:Widths()
    local cursor = 0
    for i, width in ipairs(widths) do
        local column = columns[i]
        if x >= cursor and x < cursor + width then
            if not column.sortable then return end
            local direction = (self.sortKey == column.key and self.sortDirection == "asc") and "desc" or "asc"
            self:SetSort(column.key, direction)
            if self.OnSort then self:OnSort(column.key, direction) end
            return
        end
        cursor = cursor + width
    end
end

function PANEL:PaintHeader(w, h)
    Draw.Box(0, 0, w, h, Theme.Color("surface"), S(4))
    local font = Fonts.Get("sm", "semibold")
    local widths, columns = self:Widths()
    local x = 0
    for i, width in ipairs(widths) do
        local column = columns[i]
        Draw.Text(Draw.Ellipsis(column.label, font, math.max(0, width - S(28))), font, x + S(10), h / 2, Theme.Color("textMuted"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if column.sortable and self.sortKey == column.key then
            local size = S(12)
            Draw.Icon(self.sortDirection == "asc" and "chevron_up" or "chevron_down", x + width - size - S(8), math.floor((h - size) / 2), size, Theme.Color("text"))
        end
        x = x + width
    end
end

function PANEL:PaintRow(row, index, x, y, w, h, hovered, selected)
    local font = Fonts.Get("sm")
    local columns = self:VisibleColumns(self:GetWide() - S(10))
    local cursor = x
    for i, width in ipairs(columnWidths(columns, w)) do
        local column = columns[i]
        if column.paint then
            column.paint(row, cursor, y, width, h, hovered, selected)
        else
            local value = column.format and column.format(row, index) or row[column.key]
            Draw.Text(Draw.Ellipsis(tostring(value == nil and "" or value), font, math.max(0, width - S(16))), font, cursor + S(10), y + h / 2, Theme.Color(column.colorToken or "text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        cursor = cursor + width
    end
end

vgui.Register("PLib.Table", PANEL, "Panel")

local PAGER = {}

function PAGER:Init()
    self.page, self.pages = 1, 1
    UI.ScaledTall(self, 32)
    self.previous = vgui.Create("PLib.IconButton", self)
    self.previous:SetIcon("chevron_left")
    self.previous:SetVariant("subtle")
    self.previous.DoClick = function() self:Go(self.page - 1) end
    UI.SetTooltip(self.previous, PLib.L("ui.previous"))
    self.following = vgui.Create("PLib.IconButton", self)
    self.following:SetIcon("chevron_right")
    self.following:SetVariant("subtle")
    self.following.DoClick = function() self:Go(self.page + 1) end
    UI.SetTooltip(self.following, PLib.L("ui.next"))
end

function PAGER:SetPage(page, pages)
    self.pages = math.max(1, pages or self.pages)
    self.page = UI.Clamp(page, 1, self.pages)
    self.previous:SetEnabled(self.page > 1)
    self.following:SetEnabled(self.page < self.pages)
end

function PAGER:Go(page)
    page = UI.Clamp(page, 1, self.pages)
    if page == self.page then return end
    self:SetPage(page)
    if self.OnPage then self:OnPage(page) end
end

function PAGER:PerformLayout(w, h)
    self.previous:SetSize(h, h)
    self.previous:SetPos(0, 0)
    self.following:SetSize(h, h)
    self.following:SetPos(w - h, 0)
end

function PAGER:Paint(w, h)
    Draw.Text(PLib.L("ui.page", { page = self.page, pages = self.pages }), Fonts.Get("sm", "medium"), w / 2, h / 2, Theme.Color("textMuted"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

vgui.Register("PLib.Pager", PAGER, "Panel")
