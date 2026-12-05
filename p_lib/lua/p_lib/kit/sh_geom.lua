local G = {}
PLib.Geom = G

local min, max, sqrt, abs, huge = math.min, math.max, math.sqrt, math.abs, math.huge

function G.RectContains(x, y, w, h, px, py)
    return px >= x and py >= y and px < x + w and py < y + h
end

function G.RectIntersects(ax, ay, aw, ah, bx, by, bw, bh)
    return ax < bx + bw and bx < ax + aw and ay < by + bh and by < ay + ah
end

function G.RectIntersection(ax, ay, aw, ah, bx, by, bw, bh)
    local x1, y1 = max(ax, bx), max(ay, by)
    local x2, y2 = min(ax + aw, bx + bw), min(ay + ah, by + bh)
    if x2 <= x1 or y2 <= y1 then return nil end
    return x1, y1, x2 - x1, y2 - y1
end

function G.RectUnion(ax, ay, aw, ah, bx, by, bw, bh)
    local x1, y1 = min(ax, bx), min(ay, by)
    return x1, y1, max(ax + aw, bx + bw) - x1, max(ay + ah, by + bh) - y1
end

function G.Fit(contentW, contentH, boxW, boxH)
    if contentW <= 0 or contentH <= 0 then return 0, 0 end
    local scale = min(boxW / contentW, boxH / contentH)
    return contentW * scale, contentH * scale
end

function G.Cover(contentW, contentH, boxW, boxH)
    if contentW <= 0 or contentH <= 0 then return 0, 0 end
    local scale = max(boxW / contentW, boxH / contentH)
    return contentW * scale, contentH * scale
end

function G.Center(w, h, boxW, boxH)
    return (boxW - w) / 2, (boxH - h) / 2
end

local function point(poly, i)
    local p = poly[i]
    if type(p) == "table" then return p.x or p[1], p.y or p[2] end
    return poly[i * 2 - 1], poly[i * 2]
end

local function count(poly)
    if type(poly[1]) == "table" then return #poly end
    return #poly / 2
end

function G.PointInPolygon(px, py, poly)
    local n = count(poly)
    local inside = false
    local jx, jy = point(poly, n)
    for i = 1, n do
        local ix, iy = point(poly, i)
        if (iy > py) ~= (jy > py) and px < (jx - ix) * (py - iy) / (jy - iy) + ix then
            inside = not inside
        end
        jx, jy = ix, iy
    end
    return inside
end

function G.PolygonArea(poly)
    local n = count(poly)
    local area = 0
    local jx, jy = point(poly, n)
    for i = 1, n do
        local ix, iy = point(poly, i)
        area = area + (jx * iy - ix * jy)
        jx, jy = ix, iy
    end
    return area / 2
end

function G.PolygonCentroid(poly)
    local n = count(poly)
    local area, cx, cy = 0, 0, 0
    local jx, jy = point(poly, n)
    for i = 1, n do
        local ix, iy = point(poly, i)
        local cross = jx * iy - ix * jy
        area = area + cross
        cx = cx + (jx + ix) * cross
        cy = cy + (jy + iy) * cross
        jx, jy = ix, iy
    end
    if area == 0 then
        local sx, sy = 0, 0
        for i = 1, n do
            local x, y = point(poly, i)
            sx, sy = sx + x, sy + y
        end
        return sx / n, sy / n
    end
    area = area * 3
    return cx / area, cy / area
end

function G.ConvexHull(points)
    local list = {}
    for i = 1, count(points) do
        local x, y = point(points, i)
        list[i] = { x, y }
    end
    table.sort(list, function(a, b)
        if a[1] ~= b[1] then return a[1] < b[1] end
        return a[2] < b[2]
    end)
    if #list < 3 then return list end
    local function cross(o, a, b) return (a[1] - o[1]) * (b[2] - o[2]) - (a[2] - o[2]) * (b[1] - o[1]) end
    local hull = {}
    for i = 1, #list do
        while #hull >= 2 and cross(hull[#hull - 1], hull[#hull], list[i]) <= 0 do hull[#hull] = nil end
        hull[#hull + 1] = list[i]
    end
    local lower = #hull + 1
    for i = #list - 1, 1, -1 do
        while #hull >= lower and cross(hull[#hull - 1], hull[#hull], list[i]) <= 0 do hull[#hull] = nil end
        hull[#hull + 1] = list[i]
    end
    hull[#hull] = nil
    return hull
end

function G.SegmentIntersection(x1, y1, x2, y2, x3, y3, x4, y4)
    local d = (x1 - x2) * (y3 - y4) - (y1 - y2) * (x3 - x4)
    if d == 0 then return nil end
    local t = ((x1 - x3) * (y3 - y4) - (y1 - y3) * (x3 - x4)) / d
    local u = -((x1 - x2) * (y1 - y3) - (y1 - y2) * (x1 - x3)) / d
    if t < 0 or t > 1 or u < 0 or u > 1 then return nil end
    return x1 + t * (x2 - x1), y1 + t * (y2 - y1)
end

function G.ClosestPointOnSegment2D(px, py, ax, ay, bx, by)
    local dx, dy = bx - ax, by - ay
    local len = dx * dx + dy * dy
    local t = 0
    if len > 0 then t = max(0, min(1, ((px - ax) * dx + (py - ay) * dy) / len)) end
    return ax + dx * t, ay + dy * t, t
end

function G.DistanceToSegment2D(px, py, ax, ay, bx, by)
    local x, y = G.ClosestPointOnSegment2D(px, py, ax, ay, bx, by)
    return sqrt((px - x) ^ 2 + (py - y) ^ 2)
end

function G.PointInAABB(px, py, pz, minX, minY, minZ, maxX, maxY, maxZ)
    return px >= minX and px <= maxX and py >= minY and py <= maxY and pz >= minZ and pz <= maxZ
end

function G.AABBOverlap(aMinX, aMinY, aMinZ, aMaxX, aMaxY, aMaxZ, bMinX, bMinY, bMinZ, bMaxX, bMaxY, bMaxZ)
    return aMinX <= bMaxX and aMaxX >= bMinX and aMinY <= bMaxY and aMaxY >= bMinY and aMinZ <= bMaxZ and aMaxZ >= bMinZ
end

function G.RayPlane(ox, oy, oz, dx, dy, dz, px, py, pz, nx, ny, nz)
    local denom = dx * nx + dy * ny + dz * nz
    if abs(denom) < 1e-9 then return nil end
    local t = ((px - ox) * nx + (py - oy) * ny + (pz - oz) * nz) / denom
    if t < 0 then return nil end
    return t
end

function G.RaySphere(ox, oy, oz, dx, dy, dz, cx, cy, cz, radius)
    local lx, ly, lz = ox - cx, oy - cy, oz - cz
    local a = dx * dx + dy * dy + dz * dz
    local b = 2 * (dx * lx + dy * ly + dz * lz)
    local c = lx * lx + ly * ly + lz * lz - radius * radius
    local disc = b * b - 4 * a * c
    if disc < 0 or a == 0 then return nil end
    local root = sqrt(disc)
    local t = (-b - root) / (2 * a)
    if t < 0 then t = (-b + root) / (2 * a) end
    if t < 0 then return nil end
    return t
end

function G.RayAABB(ox, oy, oz, dx, dy, dz, minX, minY, minZ, maxX, maxY, maxZ)
    local tmin, tmax = -huge, huge
    local origin = { ox, oy, oz }
    local dir = { dx, dy, dz }
    local lo = { minX, minY, minZ }
    local hi = { maxX, maxY, maxZ }
    for i = 1, 3 do
        if abs(dir[i]) < 1e-12 then
            if origin[i] < lo[i] or origin[i] > hi[i] then return nil end
        else
            local t1 = (lo[i] - origin[i]) / dir[i]
            local t2 = (hi[i] - origin[i]) / dir[i]
            if t1 > t2 then t1, t2 = t2, t1 end
            tmin = max(tmin, t1)
            tmax = min(tmax, t2)
            if tmin > tmax then return nil end
        end
    end
    if tmax < 0 then return nil end
    return max(tmin, 0), tmax
end
