local M = {}
PLib.Math = M

local floor, abs, sqrt, exp, min, max, sin, cos, pi, pow, huge = math.floor, math.abs, math.sqrt, math.exp, math.min, math.max, math.sin, math.cos, math.pi, math.pow, math.huge

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

M.Clamp = clamp

function M.Lerp(t, a, b) return a + (b - a) * t end

function M.InverseLerp(a, b, v)
    if a == b then return 0 end
    return (v - a) / (b - a)
end

function M.Remap(v, inMin, inMax, outMin, outMax, clamped)
    local t = M.InverseLerp(inMin, inMax, v)
    if clamped then t = clamp(t, 0, 1) end
    return outMin + (outMax - outMin) * t
end

function M.Smoothstep(edge0, edge1, x)
    local t = clamp((x - edge0) / (edge1 - edge0), 0, 1)
    return t * t * (3 - 2 * t)
end

function M.Smootherstep(edge0, edge1, x)
    local t = clamp((x - edge0) / (edge1 - edge0), 0, 1)
    return t * t * t * (t * (t * 6 - 15) + 10)
end

function M.Approach(current, target, delta)
    if current < target then return min(current + delta, target) end
    return max(current - delta, target)
end

function M.ExpDecay(current, target, rate, dt)
    return target + (current - target) * exp(-rate * dt)
end

function M.SmoothDamp(current, target, velocity, smoothTime, dt, maxSpeed)
    smoothTime = max(0.0001, smoothTime)
    local omega = 2 / smoothTime
    local x = omega * dt
    local decay = 1 / (1 + x + 0.48 * x * x + 0.235 * x * x * x)
    local change = current - target
    local origin = target
    if maxSpeed then
        local limit = maxSpeed * smoothTime
        change = clamp(change, -limit, limit)
    end
    target = current - change
    local temp = (velocity + omega * change) * dt
    velocity = (velocity - omega * temp) * decay
    local out = target + (change + temp) * decay
    if (origin - current > 0) == (out > origin) then
        out = origin
        velocity = (out - origin) / dt
    end
    return out, velocity
end

function M.Spring(current, target, velocity, stiffness, damping, dt)
    local accel = (target - current) * stiffness - velocity * damping
    velocity = velocity + accel * dt
    return current + velocity * dt, velocity
end

function M.Round(v, decimals)
    local mult = 10 ^ (decimals or 0)
    return floor(v * mult + 0.5) / mult
end

function M.RoundTo(v, step)
    if step == 0 then return v end
    return floor(v / step + 0.5) * step
end

function M.Wrap(v, lo, hi)
    local range = hi - lo
    if range == 0 then return lo end
    return lo + (v - lo) % range
end

function M.PingPong(t, length)
    t = t % (length * 2)
    return length - abs(t - length)
end

function M.WrapAngle(a)
    a = (a + 180) % 360
    if a < 0 then a = a + 360 end
    return a - 180
end

function M.AngleDelta(from, to)
    return M.WrapAngle(to - from)
end

function M.LerpAngle(t, a, b)
    return a + M.AngleDelta(a, b) * t
end

function M.Sign(v)
    if v > 0 then return 1 end
    if v < 0 then return -1 end
    return 0
end

function M.IsFinite(v)
    return type(v) == "number" and v == v and v ~= huge and v ~= -huge
end

function M.Sum(list)
    local s = 0
    for i = 1, #list do s = s + list[i] end
    return s
end

function M.Mean(list)
    if #list == 0 then return 0 end
    return M.Sum(list) / #list
end

local function sortedCopy(list)
    local copy = {}
    for i = 1, #list do copy[i] = list[i] end
    table.sort(copy)
    return copy
end

function M.Percentile(list, p)
    local n = #list
    if n == 0 then return 0 end
    local sorted = sortedCopy(list)
    local rank = clamp(p, 0, 1) * (n - 1) + 1
    local lo = floor(rank)
    local frac = rank - lo
    if lo >= n then return sorted[n] end
    return sorted[lo] + (sorted[lo + 1] - sorted[lo]) * frac
end

function M.Median(list)
    return M.Percentile(list, 0.5)
end

function M.StdDev(list)
    local n = #list
    if n < 2 then return 0 end
    local mean = M.Mean(list)
    local acc = 0
    for i = 1, n do acc = acc + (list[i] - mean) ^ 2 end
    return sqrt(acc / (n - 1))
end

local Ease = {}
M.Ease = Ease

function Ease.linear(t) return t end
function Ease.inQuad(t) return t * t end
function Ease.outQuad(t) return t * (2 - t) end
function Ease.inOutQuad(t) if t < 0.5 then return 2 * t * t end return -1 + (4 - 2 * t) * t end
function Ease.inCubic(t) return t * t * t end
function Ease.outCubic(t) t = t - 1 return t * t * t + 1 end
function Ease.inOutCubic(t) if t < 0.5 then return 4 * t * t * t end t = 2 * t - 2 return 0.5 * t * t * t + 1 end
function Ease.inQuart(t) return t * t * t * t end
function Ease.outQuart(t) t = t - 1 return 1 - t * t * t * t end
function Ease.inOutQuart(t) if t < 0.5 then return 8 * t * t * t * t end t = t - 1 return 1 - 8 * t * t * t * t end
function Ease.inSine(t) return 1 - cos(t * pi / 2) end
function Ease.outSine(t) return sin(t * pi / 2) end
function Ease.inOutSine(t) return -(cos(pi * t) - 1) / 2 end
function Ease.inExpo(t) if t == 0 then return 0 end return pow(2, 10 * t - 10) end
function Ease.outExpo(t) if t == 1 then return 1 end return 1 - pow(2, -10 * t) end
function Ease.inOutExpo(t)
    if t == 0 or t == 1 then return t end
    if t < 0.5 then return pow(2, 20 * t - 10) / 2 end
    return (2 - pow(2, -20 * t + 10)) / 2
end
function Ease.inCirc(t) return 1 - sqrt(1 - t * t) end
function Ease.outCirc(t) t = t - 1 return sqrt(1 - t * t) end
function Ease.inBack(t) local c = 1.70158 return (c + 1) * t * t * t - c * t * t end
function Ease.outBack(t) local c = 1.70158 t = t - 1 return 1 + (c + 1) * t * t * t + c * t * t end
function Ease.inOutBack(t)
    local c = 1.70158 * 1.525
    if t < 0.5 then return (pow(2 * t, 2) * ((c + 1) * 2 * t - c)) / 2 end
    return (pow(2 * t - 2, 2) * ((c + 1) * (t * 2 - 2) + c) + 2) / 2
end
function Ease.outElastic(t)
    if t == 0 or t == 1 then return t end
    return pow(2, -10 * t) * sin((t * 10 - 0.75) * (2 * pi / 3)) + 1
end
function Ease.outBounce(t)
    local n, d = 7.5625, 2.75
    if t < 1 / d then return n * t * t end
    if t < 2 / d then t = t - 1.5 / d return n * t * t + 0.75 end
    if t < 2.5 / d then t = t - 2.25 / d return n * t * t + 0.9375 end
    t = t - 2.625 / d
    return n * t * t + 0.984375
end
function Ease.inBounce(t) return 1 - Ease.outBounce(1 - t) end
function Ease.inOutBounce(t)
    if t < 0.5 then return (1 - Ease.outBounce(1 - 2 * t)) / 2 end
    return (1 + Ease.outBounce(2 * t - 1)) / 2
end

function M.CubicBezier(x1, y1, x2, y2)
    local cx = 3 * x1
    local bx = 3 * (x2 - x1) - cx
    local ax = 1 - cx - bx
    local cy = 3 * y1
    local by = 3 * (y2 - y1) - cy
    local ay = 1 - cy - by

    local function sampleX(t) return ((ax * t + bx) * t + cx) * t end
    local function sampleY(t) return ((ay * t + by) * t + cy) * t end
    local function slopeX(t) return (3 * ax * t + 2 * bx) * t + cx end

    local function solve(x)
        local t = x
        for _ = 1, 8 do
            local err = sampleX(t) - x
            if abs(err) < 1e-6 then return t end
            local d = slopeX(t)
            if abs(d) < 1e-6 then break end
            t = t - err / d
        end
        local lo, hi = 0, 1
        t = x
        for _ = 1, 32 do
            local value = sampleX(t)
            if abs(value - x) < 1e-6 then return t end
            if x > value then lo = t else hi = t end
            t = (lo + hi) / 2
        end
        return t
    end

    return function(x)
        if x <= 0 then return 0 end
        if x >= 1 then return 1 end
        return sampleY(solve(x))
    end
end

Ease.ease = M.CubicBezier(0.25, 0.1, 0.25, 1)
Ease.easeIn = M.CubicBezier(0.42, 0, 1, 1)
Ease.easeOut = M.CubicBezier(0, 0, 0.58, 1)
Ease.easeInOut = M.CubicBezier(0.42, 0, 0.58, 1)

function M.Tween(t, from, to, easing)
    local fn = type(easing) == "function" and easing or Ease[easing or "linear"] or Ease.linear
    return from + (to - from) * fn(clamp(t, 0, 1))
end

-- Axis scale with round steps (1, 2, 2.5, 5 x 10^n) covering [lo, hi] in about `ticks` intervals.
function M.NiceScale(lo, hi, ticks)
    ticks = math.max(1, ticks or 4)
    if lo == nil or hi == nil or lo ~= lo or hi ~= hi then lo, hi = 0, 1 end
    if hi < lo then lo, hi = hi, lo end
    if hi == lo then
        if hi == 0 then hi = 1 else lo, hi = math.min(0, lo), math.max(0, hi) end
        if hi == lo then hi = lo + 1 end
    end
    local raw = (hi - lo) / ticks
    local magnitude = 10 ^ math.floor(math.log10(raw))
    local step = magnitude * 10
    for _, f in ipairs({ 1, 2, 2.5, 5, 10 }) do
        if raw <= f * magnitude + 1e-12 then
            step = f * magnitude
            break
        end
    end
    local first = math.floor(lo / step + 1e-9) * step
    local last = math.ceil(hi / step - 1e-9) * step
    return first, last, step
end
