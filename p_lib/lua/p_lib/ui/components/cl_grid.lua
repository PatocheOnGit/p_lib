local UI = PLib.UI
local S, Layout = UI.S, UI.Layout

local PANEL = {}

function PANEL:Init()
    self.minCell = 180
    self.cellHeight = 40
    self.gap = 8
    self.autoHeight = true
end

function PANEL:SetMinCellWidth(px)
    self.minCell = px
    self:InvalidateLayout()
end

function PANEL:SetCellHeight(px)
    self.cellHeight = px
    self:InvalidateLayout()
end

function PANEL:SetGap(px)
    self.gap = px
    self:InvalidateLayout()
end

function PANEL:SetAutoHeight(enabled)
    self.autoHeight = enabled == true
end

function PANEL:PerformLayout(w)
    local gap, cellH = S(self.gap), S(self.cellHeight)
    local columns = Layout.GridColumns(w, S(self.minCell), gap)
    local cellW = Layout.GridCell(w, columns, gap)
    local visible = {}
    for _, child in ipairs(self:GetChildren()) do
        if child:IsVisible() then visible[#visible + 1] = child end
    end
    for i, child in ipairs(visible) do
        local column = (i - 1) % columns
        local row = math.floor((i - 1) / columns)
        child:SetPos(column * (cellW + gap), row * (cellH + gap))
        child:SetSize(cellW, cellH)
    end
    if self.autoHeight then
        local rows = math.ceil(#visible / columns)
        self:SetTall(math.max(0, rows * cellH + (rows - 1) * gap))
    end
end

vgui.Register("PLib.Grid", PANEL, "Panel")
