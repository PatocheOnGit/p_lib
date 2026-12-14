local Vec = {}
Vec.__index = Vec

local function vector(x, y, z)
    return setmetatable({ x = x or 0, y = y or 0, z = z or 0 }, Vec)
end

Vec.__add = function(a, b) return vector(a.x + b.x, a.y + b.y, a.z + b.z) end
Vec.__sub = function(a, b) return vector(a.x - b.x, a.y - b.y, a.z - b.z) end
Vec.__mul = function(a, b)
    if type(a) == "number" then return vector(b.x * a, b.y * a, b.z * a) end
    if type(b) == "number" then return vector(a.x * b, a.y * b, a.z * b) end
    return vector(a.x * b.x, a.y * b.y, a.z * b.z)
end
Vec.__unm = function(a) return vector(-a.x, -a.y, -a.z) end
Vec.__eq = function(a, b) return a.x == b.x and a.y == b.y and a.z == b.z end
Vec.__tostring = function(a) return string.format("%g %g %g", a.x, a.y, a.z) end

function Vec:SetUnpacked(x, y, z) self.x, self.y, self.z = x, y, z end
function Vec:Unpack() return self.x, self.y, self.z end
function Vec:Dot(o) return self.x * o.x + self.y * o.y + self.z * o.z end
function Vec:Length() return math.sqrt(self.x * self.x + self.y * self.y + self.z * self.z) end
function Vec:Distance(o) return (self - o):Length() end
function Vec:DistToSqr(o)
    local d = self - o
    return d.x * d.x + d.y * d.y + d.z * d.z
end

local Ang = {}
Ang.__index = Ang

local function angle(p, y, r)
    return setmetatable({ p = p or 0, y = y or 0, r = r or 0 }, Ang)
end

Ang.__eq = function(a, b) return a.p == b.p and a.y == b.y and a.r == b.r end
function Ang:SetUnpacked(p, y, r) self.p, self.y, self.r = p, y, r end
function Ang:Unpack() return self.p, self.y, self.r end

return { Vector = vector, Angle = angle, VectorMeta = Vec, AngleMeta = Ang }
