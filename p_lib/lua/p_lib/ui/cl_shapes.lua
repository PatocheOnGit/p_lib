local Shapes = {}
PLib.UI.Shapes = Shapes

local cos, sin, rad, floor, ceil, max, min, sqrt, abs = math.cos, math.sin, math.rad, math.floor, math.ceil, math.max, math.min, math.sqrt, math.abs
local surface_SetDrawColor, surface_DrawRect, surface_DrawPoly, surface_DrawLine = surface.SetDrawColor, surface.DrawRect, surface.DrawPoly, surface.DrawLine
local draw_NoTexture, draw_RoundedBox = draw.NoTexture, draw.RoundedBox

local scratch = {}
local quad = { { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 0, y = 0 } }
local cornerTables = {}

local function buffer(n)
    local list = scratch[n]
    if not list then
        list = {}
        for i = 1, n do list[i] = { x = 0, y = 0 } end
        scratch[n] = list
    end
    return list
end

local function cornerSteps(r)
    if r <= 3 then return 1 end
    if r <= 8 then return 3 end
    if r <= 18 then return 5 end
    return 8
end

local function cornerTable(steps)
    local t = cornerTables[steps]
    if t then return t end
    t = {}
    for c = 0, 3 do
        local base = 180 + c * 90
        for i = 0, steps do
            local a = rad(base + 90 * i / steps)
            t[#t + 1] = { cos(a), sin(a), c }
        end
    end
    cornerTables[steps] = t
    return t
end

local function setQuad(x1, y1, x2, y2, x3, y3, x4, y4)
    quad[1].x, quad[1].y = x1, y1
    quad[2].x, quad[2].y = x2, y2
    quad[3].x, quad[3].y = x3, y3
    quad[4].x, quad[4].y = x4, y4
    surface_DrawPoly(quad)
end

function Shapes.RectPath(x, y, w, h, corner, r)
    r = min(r or 0, floor(min(w, h) * 0.5))
    if corner == "round" and r > 0 then
        local steps = cornerSteps(r)
        local t = cornerTable(steps)
        local path = buffer(#t)
        local cx = { x + r, x + w - r, x + w - r, x + r }
        local cy = { y + r, y + r, y + h - r, y + h - r }
        for i, entry in ipairs(t) do
            local c = entry[3] + 1
            path[i].x, path[i].y = cx[c] + entry[1] * r, cy[c] + entry[2] * r
        end
        return path
    elseif corner == "cut" and r > 0 then
        local p = buffer(8)
        p[1].x, p[1].y = x + r, y
        p[2].x, p[2].y = x + w - r, y
        p[3].x, p[3].y = x + w, y + r
        p[4].x, p[4].y = x + w, y + h - r
        p[5].x, p[5].y = x + w - r, y + h
        p[6].x, p[6].y = x + r, y + h
        p[7].x, p[7].y = x, y + h - r
        p[8].x, p[8].y = x, y + r
        return p
    elseif corner == "notch" and r > 0 then
        local p = buffer(6)
        p[1].x, p[1].y = x, y
        p[2].x, p[2].y = x + w - r, y
        p[3].x, p[3].y = x + w, y + r
        p[4].x, p[4].y = x + w, y + h
        p[5].x, p[5].y = x + r, y + h
        p[6].x, p[6].y = x, y + h - r
        return p
    elseif corner == "slant" and r > 0 then
        local p = buffer(4)
        p[1].x, p[1].y = x + r, y
        p[2].x, p[2].y = x + w, y
        p[3].x, p[3].y = x + w - r, y + h
        p[4].x, p[4].y = x, y + h
        return p
    end
    local p = buffer(4)
    p[1].x, p[1].y = x, y
    p[2].x, p[2].y = x + w, y
    p[3].x, p[3].y = x + w, y + h
    p[4].x, p[4].y = x, y + h
    return p
end

local function pixelRects(x, y, w, h, s, fn)
    s = max(1, min(s, floor(min(w, h) / 4)))
    fn(x + 2 * s, y, w - 4 * s, s)
    fn(x + s, y + s, w - 2 * s, s)
    fn(x, y + 2 * s, w, h - 4 * s)
    fn(x + s, y + h - 2 * s, w - 2 * s, s)
    fn(x + 2 * s, y + h - s, w - 4 * s, s)
end

function Shapes.Fill(x, y, w, h, color, corner, r)
    if w <= 0 or h <= 0 or not color or color.a <= 0 then return end
    r = r or 0
    if corner == "round" and r > 0 then
        draw_RoundedBox(min(floor(r), floor(min(w, h) * 0.5)), x, y, w, h, color)
        return
    end
    surface_SetDrawColor(color)
    if corner == "pixel" and r > 0 then
        pixelRects(x, y, w, h, r, surface_DrawRect)
        return
    end
    if not corner or corner == "none" or r <= 0 then
        surface_DrawRect(x, y, w, h)
        return
    end
    draw_NoTexture()
    surface_DrawPoly(Shapes.RectPath(x, y, w, h, corner, r))
end

local function strokePath(path, n, t)
    if t <= 1 then
        for i = 1, n do
            local a, b = path[i], path[i % n + 1]
            surface_DrawLine(a.x, a.y, b.x, b.y)
        end
        return
    end
    draw_NoTexture()
    for i = 1, n do
        local a, b = path[i], path[i % n + 1]
        local dx, dy = b.x - a.x, b.y - a.y
        local len = sqrt(dx * dx + dy * dy)
        if len > 0.01 then
            local nx, ny = -dy / len * t, dx / len * t
            setQuad(a.x, a.y, b.x, b.y, b.x + nx, b.y + ny, a.x + nx, a.y + ny)
        end
    end
end

function Shapes.Stroke(x, y, w, h, color, t, corner, r)
    if not t or t <= 0 or w <= 0 or h <= 0 or not color or color.a <= 0 then return end
    r = r or 0
    surface_SetDrawColor(color)
    if not corner or corner == "none" or r <= 0 then
        surface.DrawOutlinedRect(floor(x), floor(y), floor(w), floor(h), max(1, floor(t)))
        return
    end
    if corner == "pixel" then
        local s = max(1, min(r, floor(min(w, h) / 4)))
        t = max(1, floor(t))
        surface_DrawRect(x + 2 * s, y, w - 4 * s, t)
        surface_DrawRect(x + 2 * s, y + h - t, w - 4 * s, t)
        surface_DrawRect(x, y + 2 * s, t, h - 4 * s)
        surface_DrawRect(x + w - t, y + 2 * s, t, h - 4 * s)
        surface_DrawRect(x + s, y + s, s + t, t)
        surface_DrawRect(x + s, y + s, t, s + t)
        surface_DrawRect(x + w - 2 * s - t, y + s, s + t, t)
        surface_DrawRect(x + w - s - t, y + s, t, s + t)
        surface_DrawRect(x + s, y + h - s - t, s + t, t)
        surface_DrawRect(x + s, y + h - 2 * s - t, t, s + t)
        surface_DrawRect(x + w - 2 * s - t, y + h - s - t, s + t, t)
        surface_DrawRect(x + w - s - t, y + h - 2 * s - t, t, s + t)
        return
    end
    local path = Shapes.RectPath(x, y, w, h, corner, r)
    strokePath(path, #path, t)
end

local function arcSteps(span, radius)
    return max(2, min(64, ceil(abs(span) / max(2, 900 / max(radius, 10)))))
end

function Shapes.FillSegment(cx, cy, r0, r1, a0, a1, color)
    if not color or color.a <= 0 or r1 <= r0 then return end
    surface_SetDrawColor(color)
    draw_NoTexture()
    local steps = arcSteps(a1 - a0, r1)
    local prevC, prevS = cos(rad(a0)), sin(rad(a0))
    for i = 1, steps do
        local a = rad(a0 + (a1 - a0) * i / steps)
        local c, s = cos(a), sin(a)
        setQuad(cx + prevC * r0, cy + prevS * r0, cx + prevC * r1, cy + prevS * r1, cx + c * r1, cy + s * r1, cx + c * r0, cy + s * r0)
        prevC, prevS = c, s
    end
end

function Shapes.SegmentPath(cx, cy, r0, r1, a0, a1)
    local steps = arcSteps(a1 - a0, r1)
    local n = (steps + 1) * 2
    local path = buffer(n)
    for i = 0, steps do
        local a = rad(a0 + (a1 - a0) * i / steps)
        local p = path[i + 1]
        p.x, p.y = cx + cos(a) * r1, cy + sin(a) * r1
        local q = path[n - i]
        q.x, q.y = cx + cos(a) * r0, cy + sin(a) * r0
    end
    return path, n
end

function Shapes.StrokeSegment(cx, cy, r0, r1, a0, a1, color, t)
    if not t or t <= 0 or not color or color.a <= 0 then return end
    surface_SetDrawColor(color)
    local path, n = Shapes.SegmentPath(cx, cy, r0, r1, a0, a1)
    strokePath(path, n, t)
end

function Shapes.Arc(cx, cy, r, a0, a1, t, color)
    Shapes.FillSegment(cx, cy, r - t * 0.5, r + t * 0.5, a0, a1, color)
end

function Shapes.Ring(cx, cy, r, t, color)
    Shapes.FillSegment(cx, cy, r - t, r, 0, 360, color)
end

function Shapes.Circle(cx, cy, r, color)
    if not color or color.a <= 0 or r <= 0 then return end
    if r <= 12 then
        draw_RoundedBox(floor(r), cx - r, cy - r, r * 2, r * 2, color)
        return
    end
    local steps = min(64, max(16, floor(r / 2)))
    local path = buffer(steps)
    for i = 1, steps do
        local a = rad(360 * (i - 1) / steps)
        path[i].x, path[i].y = cx + cos(a) * r, cy + sin(a) * r
    end
    surface_SetDrawColor(color)
    draw_NoTexture()
    surface_DrawPoly(path)
end

function Shapes.Polygon(points, color)
    if not color or color.a <= 0 then return end
    surface_SetDrawColor(color)
    draw_NoTexture()
    surface_DrawPoly(points)
end

function Shapes.Line(x1, y1, x2, y2, t, color)
    if not color or color.a <= 0 then return end
    surface_SetDrawColor(color)
    if not t or t <= 1 then
        surface_DrawLine(x1, y1, x2, y2)
        return
    end
    local dx, dy = x2 - x1, y2 - y1
    local len = sqrt(dx * dx + dy * dy)
    if len < 0.01 then return end
    local nx, ny = -dy / len * t * 0.5, dx / len * t * 0.5
    draw_NoTexture()
    setQuad(x1 - nx, y1 - ny, x2 - nx, y2 - ny, x2 + nx, y2 + ny, x1 + nx, y1 + ny)
end

function Shapes.Quad(x1, y1, x2, y2, x3, y3, x4, y4, color)
    if not color or color.a <= 0 then return end
    surface_SetDrawColor(color)
    draw_NoTexture()
    setQuad(x1, y1, x2, y2, x3, y3, x4, y4)
end
