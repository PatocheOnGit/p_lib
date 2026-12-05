local Zones = { zones = {}, order = {}, inside = setmetatable({}, { __mode = "k" }), events = PLib.Events.New(), cursor = 0 }
PLib.Zones = Zones

local Geom = PLib.Geom
local TIMER = "PLib.Zones"
local TICK = 0.1
local ID_PATTERN = "^[%a][%w_%.%-]*$"

local function vec(v)
    assert(v and v.x and v.y and v.z, "Zones: vector expected")
    return Vector(v.x, v.y, v.z)
end

local function normalize(shape)
    local kind = shape.type
    if kind == "box" then
        local a, b = vec(shape.min), vec(shape.max)
        local mins = Vector(math.min(a.x, b.x), math.min(a.y, b.y), math.min(a.z, b.z))
        local maxs = Vector(math.max(a.x, b.x), math.max(a.y, b.y), math.max(a.z, b.z))
        return { type = "box", min = mins, max = maxs, bmin = mins, bmax = maxs }
    elseif kind == "sphere" then
        local c, r = vec(shape.center), shape.radius
        assert(type(r) == "number" and r > 0, "Zones: sphere radius must be positive")
        return { type = "sphere", center = c, radius = r, r2 = r * r, bmin = c - Vector(r, r, r), bmax = c + Vector(r, r, r) }
    elseif kind == "prism" then
        local points = shape.points
        assert(type(points) == "table" and #points >= 6 and #points % 2 == 0, "Zones: prism needs at least 3 points {x1, y1, x2, y2, ...}")
        assert(type(shape.zMin) == "number" and type(shape.zMax) == "number" and shape.zMax > shape.zMin, "Zones: prism needs zMin < zMax")
        local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
        for i = 1, #points, 2 do
            minX, maxX = math.min(minX, points[i]), math.max(maxX, points[i])
            minY, maxY = math.min(minY, points[i + 1]), math.max(maxY, points[i + 1])
        end
        local copy = {}
        for i = 1, #points do copy[i] = points[i] end
        return { type = "prism", points = copy, zMin = shape.zMin, zMax = shape.zMax, bmin = Vector(minX, minY, shape.zMin), bmax = Vector(maxX, maxY, shape.zMax) }
    end
    error("Zones: unknown shape type " .. tostring(kind), 3)
end

local function contains(shape, p)
    if p.x < shape.bmin.x or p.x > shape.bmax.x or p.y < shape.bmin.y or p.y > shape.bmax.y or p.z < shape.bmin.z or p.z > shape.bmax.z then return false end
    if shape.type == "box" then return true end
    if shape.type == "sphere" then
        local c = shape.center
        local dx, dy, dz = p.x - c.x, p.y - c.y, p.z - c.z
        return dx * dx + dy * dy + dz * dz <= shape.r2
    end
    return Geom.PointInPolygon(p.x, p.y, shape.points)
end

local function ensureTimer()
    if next(Zones.zones) == nil then
        timer.Remove(TIMER)
        return
    end
    if not timer.Exists(TIMER) then timer.Create(TIMER, TICK, 0, Zones.Tick) end
end

function Zones.Define(id, shape, opts)
    assert(type(id) == "string" and string.find(id, ID_PATTERN), "Zones.Define: invalid id")
    local zone = normalize(shape)
    zone.id = id
    zone.data = opts and opts.data or {}
    zone.track = not opts or opts.track ~= false
    if not Zones.zones[id] then Zones.order[#Zones.order + 1] = id end
    Zones.zones[id] = zone
    ensureTimer()
    return zone
end

function Zones.Remove(id)
    if not Zones.zones[id] then return false end
    Zones.zones[id] = nil
    for i, other in ipairs(Zones.order) do
        if other == id then
            table.remove(Zones.order, i)
            break
        end
    end
    for ply, set in pairs(Zones.inside) do
        if set[id] then
            set[id] = nil
            if IsValid(ply) then Zones.Fire("leave", ply, id) end
        end
    end
    ensureTimer()
    return true
end

function Zones.Get(id) return Zones.zones[id] end

function Zones.Contains(zone, pos)
    if type(zone) == "string" then zone = Zones.zones[zone] end
    return zone ~= nil and contains(zone, pos)
end

function Zones.At(pos)
    local out = {}
    for _, id in ipairs(Zones.order) do
        if contains(Zones.zones[id], pos) then out[#out + 1] = id end
    end
    return out
end

function Zones.Inside(ply)
    return Zones.inside[ply] or {}
end

function Zones.IsInside(ply, id)
    local set = Zones.inside[ply]
    return set ~= nil and set[id] == true
end

function Zones.PlayersIn(id)
    local out = {}
    for ply, set in pairs(Zones.inside) do
        if set[id] and IsValid(ply) then out[#out + 1] = ply end
    end
    return out
end

function Zones.On(event, owner, fn)
    Zones.events:On(event, owner, fn)
end

function Zones.Fire(event, ply, id)
    local zone = Zones.zones[id] or { id = id }
    Zones.events:Emit(event, ply, zone)
    PLib.Util.RunHook(event == "enter" and "PLib.Zones.OnEnter" or "PLib.Zones.OnLeave", ply, zone)
end

function Zones.Check(ply)
    local set = Zones.inside[ply]
    if not set then
        set = {}
        Zones.inside[ply] = set
    end
    local pos = ply:GetPos()
    for _, id in ipairs(Zones.order) do
        local zone = Zones.zones[id]
        if zone.track then
            local now = contains(zone, pos)
            if now and not set[id] then
                set[id] = true
                Zones.Fire("enter", ply, id)
            elseif not now and set[id] then
                set[id] = nil
                Zones.Fire("leave", ply, id)
            end
        end
    end
end

local function tracked()
    if SERVER then return player.GetAll() end
    local ply = LocalPlayer()
    return IsValid(ply) and { ply } or {}
end

function Zones.Tick()
    local players = tracked()
    local count = #players
    if count == 0 then return end
    local Config = PLib.Config
    local interval = Config.Get("p_lib.zoneInterval") or 0.25
    local perTick = math.max(1, math.ceil(count * TICK / interval))
    for _ = 1, math.min(perTick, count) do
        Zones.cursor = Zones.cursor % count + 1
        local ply = players[Zones.cursor]
        if IsValid(ply) then Zones.Check(ply) end
    end
end

if SERVER then
    hook.Add("PlayerDisconnected", "PLib.Zones", function(ply) Zones.inside[ply] = nil end)
end

PLib.Self.Config.Define("zoneInterval", { category = "world", type = "number", default = 0.25, min = 0.1, max = 5 })
