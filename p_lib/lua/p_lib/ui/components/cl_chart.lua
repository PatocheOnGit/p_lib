local UI = PLib.UI
local S, Draw, Theme, Fonts, Shapes = UI.S, UI.Draw, UI.Theme, UI.Fonts, UI.Shapes
local Math = PLib.Math

local PALETTE = { "primary", "success", "warning", "info", "danger" }

local CHART = {}

function CHART:Init()
    self.kind = "line"
    self.series = {}
    self.labels = {}
    self.format = function(v) return PLib.Format.Number(v, math.abs(v) < 10 and v % 1 ~= 0 and 1 or 0) end
    self:SetMouseInputEnabled(true)
end

function CHART:SetKind(kind)
    self.kind = (kind == "bar" or kind == "area" or kind == "donut") and kind or "line"
end

function CHART:SetSeries(series)
    self.series = {}
    for i, entry in ipairs(series or {}) do
        self.series[i] = { name = entry.name or ("#" .. i), values = entry.values or {}, token = entry.color or PALETTE[(i - 1) % #PALETTE + 1] }
    end
    self.scale = nil
end

function CHART:SetLabels(labels) self.labels = labels or {} end
function CHART:SetFormat(fn) self.format = fn end
function CHART:SetRange(lo, hi) self.range = { lo, hi } self.scale = nil end

function CHART:Count()
    local n = 0
    for _, s in ipairs(self.series) do n = math.max(n, #s.values) end
    return n
end

function CHART:Scale()
    if self.scale then return self.scale end
    local lo, hi = math.huge, -math.huge
    for _, s in ipairs(self.series) do
        for _, v in ipairs(s.values) do lo, hi = math.min(lo, v), math.max(hi, v) end
    end
    if lo == math.huge then lo, hi = 0, 1 end
    if self.kind ~= "line" then lo = math.min(lo, 0) end
    if self.range then lo, hi = self.range[1] or lo, self.range[2] or hi end
    local first, last, step = Math.NiceScale(lo, hi, 4)
    self.scale = { lo = first, hi = last, step = step }
    return self.scale
end

local function paintDonut(self, w, h)
    local slices, total = {}, 0
    local values = self.series[1] and self.series[1].values or {}
    for i, v in ipairs(values) do
        if v > 0 then
            total = total + v
            slices[#slices + 1] = { value = v, label = self.labels[i] or ("#" .. i), token = PALETTE[(i - 1) % #PALETTE + 1] }
        end
    end
    local r = math.min(w * 0.45, h) / 2 - S(4)
    local cx, cy = r + S(4), h / 2
    if total <= 0 then
        Shapes.Ring(cx, cy, r, S(14), Theme.Color("surfaceActive"))
        return
    end
    local angle = -90
    local font = Fonts.Get("sm")
    local ly = cy - #slices * S(11)
    for _, slice in ipairs(slices) do
        local sweep = slice.value / total * 360
        Shapes.FillSegment(cx, cy, r - S(16), r, angle, angle + sweep - (#slices > 1 and 1 or 0), Theme.Color(slice.token))
        angle = angle + sweep
        Draw.Box(cx + r + S(16), ly + S(5), S(12), S(12), Theme.Color(slice.token), S(3))
        Draw.Text(string.format("%s  %s (%d%%)", slice.label, self.format(slice.value), math.floor(slice.value / total * 100 + 0.5)), font, cx + r + S(34), ly + S(11), Theme.Color("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        ly = ly + S(22)
    end
end

function CHART:Paint(w, h)
    Draw.Box(0, 0, w, h, Theme.Color("surface"), S(Theme.Get().radius))
    if self.kind == "donut" then return paintDonut(self, w, h) end
    local font = Fonts.Get("xs")
    local scale = self:Scale()
    local left, right, top, bottom = S(48), S(12), S(12), S(24)
    local pw, ph = w - left - right, h - top - bottom
    if pw <= 0 or ph <= 0 then return end
    local function y(v) return top + ph - (v - scale.lo) / (scale.hi - scale.lo) * ph end
    local grid, muted = Theme.Color("border"), Theme.Color("textMuted")
    local v = scale.lo
    while v <= scale.hi + scale.step * 0.5 do
        local gy = math.floor(y(v))
        surface.SetDrawColor(grid)
        surface.DrawLine(left, gy, w - right, gy)
        Draw.Text(self.format(v), font, left - S(6), gy, muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        v = v + scale.step
    end
    local n = self:Count()
    if n == 0 then return end
    local bars = self.kind == "bar"
    local slot = pw / (bars and n or math.max(1, n - 1))
    local function x(i) return bars and (left + (i - 0.5) * slot) or (left + (i - 1) * slot) end
    local every = math.max(1, math.ceil(n / math.max(1, math.floor(pw / S(64)))))
    for i = 1, n, every do
        if self.labels[i] then Draw.Text(tostring(self.labels[i]), font, x(i), h - bottom / 2, muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER) end
    end
    local base = y(math.max(scale.lo, math.min(0, scale.hi)))
    if bars then
        local groups = #self.series
        local bw = math.max(1, math.floor(slot * 0.7 / groups))
        for si, s in ipairs(self.series) do
            local color = Theme.Color(s.token)
            for i, value in ipairs(s.values) do
                local bx = math.floor(x(i) - bw * groups / 2 + (si - 1) * bw)
                local top1 = y(value)
                Draw.Box(bx, math.min(top1, base), bw - 1, math.max(1, math.abs(base - top1)), color, S(2))
            end
        end
    else
        for _, s in ipairs(self.series) do
            local color = Theme.Color(s.token)
            local fill = self.kind == "area" and UI.WithAlpha(color, 60) or nil
            for i = 2, #s.values do
                local x1, y1, x2, y2 = x(i - 1), y(s.values[i - 1]), x(i), y(s.values[i])
                if fill then Shapes.Quad(x1, base, x1, y1, x2, y2, x2, base, fill) end
                Shapes.Line(x1, y1, x2, y2, S(2), color)
            end
        end
    end
    if self:IsHovered() then
        local mx = self:CursorPos()
        local index = bars and math.floor((mx - left) / slot) + 1 or math.floor((mx - left) / slot + 0.5) + 1
        if index >= 1 and index <= n then
            local hx = x(index)
            surface.SetDrawColor(Theme.Color("focus"))
            surface.DrawLine(hx, top, hx, top + ph)
            local lines = { tostring(self.labels[index] or ("#" .. index)) }
            for _, s in ipairs(self.series) do
                if s.values[index] then lines[#lines + 1] = s.name .. ": " .. self.format(s.values[index]) end
            end
            local tw = 0
            for _, line in ipairs(lines) do tw = math.max(tw, Draw.TextSize(line, font)) end
            local bx = math.min(hx + S(8), w - tw - S(16))
            Draw.Box(bx, top, tw + S(12), #lines * S(16) + S(8), Theme.Color("header"), S(4))
            for i, line in ipairs(lines) do Draw.Text(line, font, bx + S(6), top + S(4) + (i - 1) * S(16), Theme.Color("text")) end
        end
    end
end

vgui.Register("PLib.Chart", CHART, "Panel")
