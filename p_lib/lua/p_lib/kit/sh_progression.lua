local P = {}
PLib.Progression = P

local floor, max, min, huge = math.floor, math.max, math.min, math.huge

local Curve = {}
Curve.__index = Curve

local KINDS = { linear = true, exponential = true, power = true, table = true }

function P.Curve(def)
    assert(type(def) == "table" and KINDS[def.type], "Progression.Curve: type must be linear, exponential, power or table")
    local curve = setmetatable({
        kind = def.type,
        base = def.base or 100,
        step = def.step or 0,
        factor = def.factor or 1.5,
        exponent = def.exponent or 2,
        thresholds = def.thresholds,
        maxLevel = def.maxLevel or (def.thresholds and #def.thresholds) or 1000,
    }, Curve)
    if curve.kind == "table" then
        assert(type(curve.thresholds) == "table" and curve.thresholds[1] == 0, "Progression.Curve: thresholds must start at 0")
        for i = 2, #curve.thresholds do
            assert(curve.thresholds[i] > curve.thresholds[i - 1], "Progression.Curve: thresholds must increase")
        end
    end
    return curve
end

function Curve:XpFor(level)
    level = floor(level)
    if level <= 1 then return 0 end
    level = min(level, self.maxLevel)
    local n = level - 1
    local kind = self.kind
    if kind == "linear" then
        return n * self.base + self.step * n * (n - 1) / 2
    elseif kind == "exponential" then
        if self.factor == 1 then return n * self.base end
        return floor(self.base * (self.factor ^ n - 1) / (self.factor - 1) + 0.5)
    elseif kind == "power" then
        return floor(self.base * n ^ self.exponent + 0.5)
    end
    return self.thresholds[level] or self.thresholds[#self.thresholds]
end

function Curve:LevelFor(xp)
    if xp <= 0 then return 1 end
    local lo, hi = 1, self.maxLevel
    while lo < hi do
        local mid = floor((lo + hi + 1) / 2)
        if self:XpFor(mid) <= xp then lo = mid else hi = mid - 1 end
    end
    return lo
end

function Curve:Progress(xp)
    local level = self:LevelFor(xp)
    local current = self:XpFor(level)
    if level >= self.maxLevel then return level, xp - current, 0, 1 end
    local nextXp = self:XpFor(level + 1)
    local needed = nextXp - current
    return level, xp - current, needed, needed > 0 and (xp - current) / needed or 1
end

function P.RoundNice(value, digits)
    if value == 0 then return 0 end
    digits = digits or 2
    local magnitude = 10 ^ (floor(math.log10(math.abs(value))) - digits + 1)
    return floor(value / magnitude + 0.5) * magnitude
end

function P.Clamp01Ratio(a, b)
    if b <= 0 then return 0 end
    return max(0, min(1, a / b))
end
