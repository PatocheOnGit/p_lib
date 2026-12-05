local Bits = {}

local floor, frexp, huge = math.floor, math.frexp, math.huge

function Bits.writer()
    return { bits = {}, n = 0 }
end

function Bits.reader(writer)
    return { bits = writer.bits, n = writer.n, pos = 0 }
end

function Bits.write(w, value, count)
    value = floor(value) % (2 ^ count)
    for _ = 1, count do
        local bit = value % 2
        w.n = w.n + 1
        w.bits[w.n] = bit
        value = (value - bit) / 2
    end
end

function Bits.read(r, count)
    local value, scale = 0, 1
    for _ = 1, count do
        r.pos = r.pos + 1
        if r.pos <= r.n then value = value + r.bits[r.pos] * scale end
        scale = scale * 2
    end
    return value
end

function Bits.left(r)
    return math.max(r.n - r.pos, 0)
end

function Bits.floatToWord(v)
    if v ~= v then return 0x7FC00000 end
    local sign = 0
    if v < 0 or (v == 0 and 1 / v < 0) then
        sign = 1
        v = -v
    end
    if v == huge then return sign * 2 ^ 31 + 0x7F800000 end
    if v == 0 then return sign * 2 ^ 31 end
    local m, e = frexp(v)
    m, e = m * 2, e - 1
    local exp = e + 127
    if exp >= 255 then return sign * 2 ^ 31 + 0x7F800000 end
    local mant
    if exp <= 0 then
        mant = floor(m * 2 ^ (22 + exp) + 0.5)
        exp = 0
    else
        mant = floor((m - 1) * 2 ^ 23 + 0.5)
        if mant >= 2 ^ 23 then
            mant = 0
            exp = exp + 1
        end
    end
    return sign * 2 ^ 31 + exp * 2 ^ 23 + mant
end

function Bits.wordToFloat(word)
    local sign = 1
    if word >= 2 ^ 31 then
        sign = -1
        word = word - 2 ^ 31
    end
    local exp, mant = floor(word / 2 ^ 23), word % 2 ^ 23
    if exp == 255 then
        if mant == 0 then return sign * huge end
        return 0 / 0
    end
    if exp == 0 then return sign * mant * 2 ^ -149 end
    return sign * (1 + mant / 2 ^ 23) * 2 ^ (exp - 127)
end

return Bits
