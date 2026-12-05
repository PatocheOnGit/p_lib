local Spatial = {}
PLib.Spatial = Spatial

local floor, cos, rad = math.floor, math.cos, math.rad

local Grid = {}
Grid.__index = Grid

local function cellKey(cx, cy, cz)
    return ((cx + 4096) * 8192 + (cy + 4096)) * 8192 + (cz + 4096)
end

function Spatial.Grid(cellSize)
    assert(type(cellSize) == "number" and cellSize >= 16, "Spatial.Grid(cellSize >= 16)")
    return setmetatable({ size = cellSize, cells = {}, items = {}, count = 0 }, Grid)
end

function Grid:Insert(item, x, y, z)
    if self.items[item] then self:Remove(item) end
    local s = self.size
    local key = cellKey(floor(x / s), floor(y / s), floor(z / s))
    local cell = self.cells[key]
    if not cell then
        cell = {}
        self.cells[key] = cell
    end
    cell[item] = true
    self.items[item] = { key = key, x = x, y = y, z = z }
    self.count = self.count + 1
end

function Grid:Remove(item)
    local entry = self.items[item]
    if not entry then return false end
    local cell = self.cells[entry.key]
    cell[item] = nil
    if next(cell) == nil then self.cells[entry.key] = nil end
    self.items[item] = nil
    self.count = self.count - 1
    return true
end

function Grid:Update(item, x, y, z)
    local entry = self.items[item]
    if entry then
        local s = self.size
        if entry.key == cellKey(floor(x / s), floor(y / s), floor(z / s)) then
            entry.x, entry.y, entry.z = x, y, z
            return
        end
    end
    self:Insert(item, x, y, z)
end

function Grid:Query(x, y, z, radius, out)
    out = out or {}
    local s = self.size
    local r2 = radius * radius
    local x0, x1 = floor((x - radius) / s), floor((x + radius) / s)
    local y0, y1 = floor((y - radius) / s), floor((y + radius) / s)
    local z0, z1 = floor((z - radius) / s), floor((z + radius) / s)
    for cx = x0, x1 do
        for cy = y0, y1 do
            for cz = z0, z1 do
                local cell = self.cells[cellKey(cx, cy, cz)]
                if cell then
                    for item in pairs(cell) do
                        local e = self.items[item]
                        local dx, dy, dz = e.x - x, e.y - y, e.z - z
                        if dx * dx + dy * dy + dz * dz <= r2 then out[#out + 1] = item end
                    end
                end
            end
        end
    end
    return out
end

function Grid:Count() return self.count end

function Spatial.PlayersInRadius(pos, radius, filter)
    local out, r2 = {}, radius * radius
    for _, ply in player.Iterator() do
        if IsValid(ply) and ply:GetPos():DistToSqr(pos) <= r2 and (not filter or filter(ply)) then out[#out + 1] = ply end
    end
    return out
end

function Spatial.PlayersInCone(origin, direction, degrees, maxDistance, filter)
    local out = {}
    local minDot = cos(rad(degrees / 2))
    local max2 = maxDistance and maxDistance * maxDistance
    for _, ply in player.Iterator() do
        if IsValid(ply) and (not filter or filter(ply)) then
            local p = ply:GetPos()
            local dx, dy, dz = p.x - origin.x, p.y - origin.y, p.z - origin.z
            local d2 = dx * dx + dy * dy + dz * dz
            if d2 > 0 and (not max2 or d2 <= max2) then
                local len = math.sqrt(d2)
                if (dx * direction.x + dy * direction.y + dz * direction.z) / len >= minDot then out[#out + 1] = ply end
            end
        end
    end
    return out
end

function Spatial.Nearest(pos, list, n)
    local scored = {}
    for i, ent in ipairs(list) do
        if IsValid(ent) then scored[#scored + 1] = { ent = ent, d = ent:GetPos():DistToSqr(pos), i = i } end
    end
    table.sort(scored, function(a, b)
        if a.d ~= b.d then return a.d < b.d end
        return a.i < b.i
    end)
    local out = {}
    for i = 1, math.min(n or 1, #scored) do out[i] = scored[i].ent end
    return out
end

function Spatial.InBox(mins, maxs, classPattern)
    local out = {}
    for _, ent in ipairs(ents.FindInBox(mins, maxs)) do
        if not classPattern or string.find(ent:GetClass(), classPattern) then out[#out + 1] = ent end
    end
    return out
end

function Spatial.Recipients(pos, radius)
    if SERVER and PLib.Sync then
        local r2 = radius * radius
        local out = {}
        for _, ply in ipairs(PLib.Sync.ReadyPlayers()) do
            if ply:GetPos():DistToSqr(pos) <= r2 then out[#out + 1] = ply end
        end
        return out
    end
    return Spatial.PlayersInRadius(pos, radius)
end

if SERVER then
    function Spatial.PVS(pos)
        local filter = RecipientFilter()
        filter:AddPVS(pos)
        return filter:GetPlayers()
    end
end
