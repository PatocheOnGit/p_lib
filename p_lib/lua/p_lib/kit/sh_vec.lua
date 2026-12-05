local V = {}
PLib.Vec = V

local sqrt, min, max, abs, atan, floor = math.sqrt, math.min, math.max, math.abs, math.atan, math.floor
local WrapAngle = PLib.Math.WrapAngle

local function set(out, x, y, z)
    out:SetUnpacked(x, y, z)
    return out
end

V.Set = set

function V.Add(out, a, b) return set(out, a.x + b.x, a.y + b.y, a.z + b.z) end
function V.Sub(out, a, b) return set(out, a.x - b.x, a.y - b.y, a.z - b.z) end
function V.Scale(out, a, s) return set(out, a.x * s, a.y * s, a.z * s) end
function V.MulAdd(out, a, b, s) return set(out, a.x + b.x * s, a.y + b.y * s, a.z + b.z * s) end

function V.Lerp(out, t, a, b)
    return set(out, a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, a.z + (b.z - a.z) * t)
end

function V.Dot(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end

function V.Cross(out, a, b)
    return set(out, a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
end

function V.LengthSqr(a) return a.x * a.x + a.y * a.y + a.z * a.z end
function V.Length(a) return sqrt(a.x * a.x + a.y * a.y + a.z * a.z) end

function V.DistSqr(a, b)
    local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
    return dx * dx + dy * dy + dz * dz
end

function V.Dist2DSqr(a, b)
    local dx, dy = a.x - b.x, a.y - b.y
    return dx * dx + dy * dy
end

function V.Normalize(out, a)
    local len = V.Length(a)
    if len == 0 then return set(out, 0, 0, 0), 0 end
    return set(out, a.x / len, a.y / len, a.z / len), len
end

function V.ClosestPointOnSegment(out, p, a, b)
    local dx, dy, dz = b.x - a.x, b.y - a.y, b.z - a.z
    local len = dx * dx + dy * dy + dz * dz
    local t = 0
    if len > 0 then t = max(0, min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy + (p.z - a.z) * dz) / len)) end
    return set(out, a.x + dx * t, a.y + dy * t, a.z + dz * t), t
end

function V.DistanceToSegment(p, a, b)
    local dx, dy, dz = b.x - a.x, b.y - a.y, b.z - a.z
    local len = dx * dx + dy * dy + dz * dz
    local t = 0
    if len > 0 then t = max(0, min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy + (p.z - a.z) * dz) / len)) end
    local cx, cy, cz = a.x + dx * t - p.x, a.y + dy * t - p.y, a.z + dz * t - p.z
    return sqrt(cx * cx + cy * cy + cz * cz)
end

local function catmull(t, p0, p1, p2, p3)
    local t2, t3 = t * t, t * t * t
    return 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)
end

function V.CatmullRom(out, t, p0, p1, p2, p3)
    return set(out, catmull(t, p0.x, p1.x, p2.x, p3.x), catmull(t, p0.y, p1.y, p2.y, p3.y), catmull(t, p0.z, p1.z, p2.z, p3.z))
end

function V.QuadraticBezier(out, t, a, c, b)
    local u = 1 - t
    local w1, w2, w3 = u * u, 2 * u * t, t * t
    return set(out, a.x * w1 + c.x * w2 + b.x * w3, a.y * w1 + c.y * w2 + b.y * w3, a.z * w1 + c.z * w2 + b.z * w3)
end

function V.CubicBezier(out, t, a, c1, c2, b)
    local u = 1 - t
    local w1, w2, w3, w4 = u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t
    return set(out,
        a.x * w1 + c1.x * w2 + c2.x * w3 + b.x * w4,
        a.y * w1 + c1.y * w2 + c2.y * w3 + b.y * w4,
        a.z * w1 + c1.z * w2 + c2.z * w3 + b.z * w4)
end

local Path = {}
Path.__index = Path

function V.Path(points, samplesPerSegment)
    assert(#points >= 2, "Vec.Path needs at least 2 points")
    local self = setmetatable({ points = points, lengths = {}, total = 0 }, Path)
    samplesPerSegment = samplesPerSegment or 16
    local px, py, pz = points[1].x, points[1].y, points[1].z
    local scratch = Vector(0, 0, 0)
    local samples = { { d = 0, t = 0 } }
    local segments = #points - 1
    for seg = 1, segments do
        for i = 1, samplesPerSegment do
            local t = (seg - 1 + i / samplesPerSegment) / segments
            self:Sample(t, scratch)
            local dx, dy, dz = scratch.x - px, scratch.y - py, scratch.z - pz
            self.total = self.total + sqrt(dx * dx + dy * dy + dz * dz)
            samples[#samples + 1] = { d = self.total, t = t }
            px, py, pz = scratch.x, scratch.y, scratch.z
        end
    end
    self.samples = samples
    return self
end

function Path:Sample(t, out)
    local points = self.points
    local segments = #points - 1
    t = max(0, min(1, t))
    local f = t * segments
    local seg = min(segments, floor(f) + 1)
    local local_t = f - (seg - 1)
    local p1, p2 = points[seg], points[seg + 1]
    local p0 = points[seg - 1] or p1
    local p3 = points[seg + 2] or p2
    return V.CatmullRom(out, local_t, p0, p1, p2, p3)
end

function Path:Length() return self.total end

function Path:At(distance, out)
    local samples = self.samples
    if distance <= 0 then return self:Sample(0, out) end
    if distance >= self.total then return self:Sample(1, out) end
    local lo, hi = 1, #samples
    while hi - lo > 1 do
        local mid = floor((lo + hi) / 2)
        if samples[mid].d < distance then lo = mid else hi = mid end
    end
    local a, b = samples[lo], samples[hi]
    local f = (distance - a.d) / (b.d - a.d)
    return self:Sample(a.t + (b.t - a.t) * f, out)
end

function V.LaunchAngles(speed, distance, height, gravity)
    local v2 = speed * speed
    local disc = v2 * v2 - gravity * (gravity * distance * distance + 2 * height * v2)
    if disc < 0 or distance <= 0 then return nil end
    local root = sqrt(disc)
    local low = atan((v2 - root) / (gravity * distance))
    local high = atan((v2 + root) / (gravity * distance))
    return low, high
end

function V.LeadTarget(out, shooter, target, targetVelocity, projectileSpeed)
    local rx, ry, rz = target.x - shooter.x, target.y - shooter.y, target.z - shooter.z
    local vx, vy, vz = targetVelocity.x, targetVelocity.y, targetVelocity.z
    local a = vx * vx + vy * vy + vz * vz - projectileSpeed * projectileSpeed
    local b = 2 * (rx * vx + ry * vy + rz * vz)
    local c = rx * rx + ry * ry + rz * rz
    local t
    if abs(a) < 1e-9 then
        if abs(b) < 1e-9 then return nil end
        t = -c / b
    else
        local disc = b * b - 4 * a * c
        if disc < 0 then return nil end
        local root = sqrt(disc)
        local t1, t2 = (-b - root) / (2 * a), (-b + root) / (2 * a)
        if t1 > 0 and t2 > 0 then t = min(t1, t2) else t = max(t1, t2) end
    end
    if not t or t <= 0 then return nil end
    return set(out, target.x + vx * t, target.y + vy * t, target.z + vz * t), t
end

function V.Predict(out, position, velocity, time, gravity)
    local drop = gravity and 0.5 * gravity * time * time or 0
    return set(out, position.x + velocity.x * time, position.y + velocity.y * time, position.z + velocity.z * time - drop)
end

function V.LerpAngle(out, t, a, b)
    out:SetUnpacked(
        a.p + WrapAngle(b.p - a.p) * t,
        a.y + WrapAngle(b.y - a.y) * t,
        a.r + WrapAngle(b.r - a.r) * t)
    return out
end
