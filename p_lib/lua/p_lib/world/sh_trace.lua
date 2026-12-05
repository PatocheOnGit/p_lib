local Trace = {}
PLib.Trace = Trace

local up = Vector(0, 0, 1)
local lineData, lineResult = {}, {}
local hullData, hullResult = {}, {}

Trace.PLAYER_MINS = Vector(-16, -16, 0)
Trace.PLAYER_MAXS = Vector(16, 16, 72)

function Trace.Line(start, endpos, filter, mask)
    lineData.start, lineData.endpos, lineData.filter = start, endpos, filter
    lineData.mask = mask or MASK_SOLID
    lineData.output = lineResult
    return util.TraceLine(lineData) or lineResult
end

function Trace.Hull(start, endpos, mins, maxs, filter, mask)
    hullData.start, hullData.endpos, hullData.mins, hullData.maxs, hullData.filter = start, endpos, mins, maxs, filter
    hullData.mask = mask or MASK_PLAYERSOLID
    hullData.output = hullResult
    return util.TraceHull(hullData) or hullResult
end

function Trace.Eye(ply, distance, filter, mask)
    local origin = ply:EyePos()
    return Trace.Line(origin, origin + ply:GetAimVector() * (distance or 4096), filter or ply, mask)
end

function Trace.LineOfSight(from, to, filter, mask)
    local tr = Trace.Line(from, to, filter, mask or MASK_VISIBLE)
    return not tr.Hit or tr.Fraction >= 0.999
end

function Trace.Ground(pos, maxDrop, filter)
    local tr = Trace.Line(pos, pos - up * (maxDrop or 1024), filter, MASK_PLAYERSOLID)
    if not tr.Hit or tr.StartSolid then return nil end
    return Vector(tr.HitPos.x, tr.HitPos.y, tr.HitPos.z)
end

function Trace.Ceiling(pos, maxUp, filter)
    maxUp = maxUp or 4096
    local tr = Trace.Line(pos, pos + up * maxUp, filter, MASK_PLAYERSOLID)
    if not tr.Hit then return maxUp end
    return tr.HitPos.z - pos.z
end

function Trace.IsFree(pos, mins, maxs, filter)
    local tr = Trace.Hull(pos, pos, mins or Trace.PLAYER_MINS, maxs or Trace.PLAYER_MAXS, filter)
    return not tr.Hit and not tr.StartSolid
end

function Trace.FindFreeSpot(origin, opts)
    opts = opts or {}
    local mins, maxs = opts.mins or Trace.PLAYER_MINS, opts.maxs or Trace.PLAYER_MAXS
    local radius, step = opts.radius or 256, opts.step or 32
    local maxDrop, filter = opts.maxDrop or 256, opts.filter
    local eye = Vector(0, 0, math.min(36, maxs.z / 2))
    local function try(x, y)
        local probe = Vector(x, y, origin.z + 4)
        local ground = Trace.Ground(probe + eye, maxDrop + eye.z, filter)
        if not ground then return nil end
        ground.z = ground.z + 1
        if math.abs(ground.z - origin.z) > maxDrop then return nil end
        if not Trace.IsFree(ground, mins, maxs, filter) then return nil end
        if opts.lineOfSight ~= false and not Trace.LineOfSight(origin + eye, ground + eye, filter) then return nil end
        return ground
    end
    local spot = try(origin.x, origin.y)
    if spot then return spot end
    for r = step, radius, step do
        local count = math.max(6, math.floor(2 * math.pi * r / step))
        for i = 0, count - 1 do
            local a = i / count * 2 * math.pi
            spot = try(origin.x + math.cos(a) * r, origin.y + math.sin(a) * r)
            if spot then return spot end
        end
    end
    return nil
end

function Trace.NavPoint(origin, radius)
    if not navmesh or not navmesh.IsLoaded or not navmesh.IsLoaded() then return nil end
    local areas = navmesh.Find(origin, radius or 512, 64, 64)
    if not areas or #areas == 0 then return nil end
    return areas[math.random(#areas)]:GetRandomPoint()
end
