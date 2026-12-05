local Random = {}
PLib.Random = Random

local band, bor, bxor, lshift, rshift, rol, tobit = bit.band, bit.bor, bit.bxor, bit.lshift, bit.rshift, bit.rol, bit.tobit
local floor, log, sqrt, cos, pi = math.floor, math.log, math.sqrt, math.cos, math.pi

local TWO32 = 4294967296

local function imul(a, b)
    local ah, al = rshift(a, 16), band(a, 0xFFFF)
    local bh, bl = rshift(b, 16), band(b, 0xFFFF)
    return tobit(al * bl + lshift(tobit(ah * bl + al * bh), 16))
end

Random.imul = imul

local function unsigned(x)
    if x < 0 then return x + TWO32 end
    return x
end

function Random.Hash(text)
    local h = tobit(0x811C9DC5)
    for i = 1, #text do
        h = imul(bxor(h, string.byte(text, i)), 0x01000193)
    end
    return unsigned(h)
end

local function splitmix(state)
    state = tobit(state + 0x9E3779B9)
    local z = state
    z = imul(bxor(z, rshift(z, 16)), 0x21F0AAAD)
    z = imul(bxor(z, rshift(z, 15)), 0x735A2D97)
    z = bxor(z, rshift(z, 15))
    return state, z
end

local Rng = {}
Rng.__index = Rng

function Random.New(seed)
    if type(seed) == "string" then seed = Random.Hash(seed) end
    seed = tobit(floor(tonumber(seed) or os.time()) % TWO32)
    local rng = setmetatable({}, Rng)
    local state, s = seed, {}
    for i = 1, 4 do
        state, s[i] = splitmix(state)
    end
    if s[1] == 0 and s[2] == 0 and s[3] == 0 and s[4] == 0 then s[1] = 1 end
    rng.s0, rng.s1, rng.s2, rng.s3 = s[1], s[2], s[3], s[4]
    return rng
end

function Rng:NextUInt()
    local s0, s1, s2, s3 = self.s0, self.s1, self.s2, self.s3
    local result = imul(rol(imul(s1, 5), 7), 9)
    local t = lshift(s1, 9)
    s2 = bxor(s2, s0)
    s3 = bxor(s3, s1)
    s1 = bxor(s1, s2)
    s0 = bxor(s0, s3)
    s2 = bxor(s2, t)
    s3 = rol(s3, 11)
    self.s0, self.s1, self.s2, self.s3 = s0, s1, s2, s3
    return unsigned(result)
end

function Rng:Next()
    return self:NextUInt() / TWO32
end

function Rng:Float(a, b)
    if a == nil then return self:Next() end
    if b == nil then a, b = 0, a end
    return a + (b - a) * self:Next()
end

function Rng:Int(a, b)
    if b < a then a, b = b, a end
    return a + floor(self:Next() * (b - a + 1))
end

function Rng:Bool(probability)
    return self:Next() < (probability or 0.5)
end

function Rng:Pick(list)
    local n = #list
    if n == 0 then return nil end
    local i = self:Int(1, n)
    return list[i], i
end

function Rng:Shuffle(list)
    for i = #list, 2, -1 do
        local j = self:Int(1, i)
        list[i], list[j] = list[j], list[i]
    end
    return list
end

function Rng:Gaussian(mean, deviation)
    local u1 = self:Next()
    if u1 < 1e-12 then u1 = 1e-12 end
    local u2 = self:Next()
    return (mean or 0) + (deviation or 1) * sqrt(-2 * log(u1)) * cos(2 * pi * u2)
end

local function weightOf(entry)
    if type(entry) ~= "table" then return 0 end
    return tonumber(entry.weight or entry[2]) or 0
end

function Rng:Weighted(entries)
    local total = 0
    for i = 1, #entries do
        local w = weightOf(entries[i])
        if w > 0 then total = total + w end
    end
    if total <= 0 then return nil end
    local roll = self:Next() * total
    for i = 1, #entries do
        local w = weightOf(entries[i])
        if w > 0 then
            if roll < w then return entries[i], i end
            roll = roll - w
        end
    end
    return entries[#entries], #entries
end

function Rng:State()
    return { self.s0, self.s1, self.s2, self.s3 }
end

function Rng:SetState(state)
    self.s0, self.s1, self.s2, self.s3 = tobit(state[1]), tobit(state[2]), tobit(state[3]), tobit(state[4])
end

local shared = Random.New(os.time())

function Random.Next() return shared:Next() end
function Random.Int(a, b) return shared:Int(a, b) end
function Random.Pick(list) return shared:Pick(list) end
function Random.Shuffle(list) return shared:Shuffle(list) end
function Random.Weighted(entries) return shared:Weighted(entries) end

local Loot = {}
Loot.__index = Loot

function Random.LootTable(entries, opts)
    opts = opts or {}
    for i, entry in ipairs(entries) do
        assert(entry.item ~= nil and weightOf(entry) >= 0, "Random.LootTable: entry " .. i .. " needs item and weight")
    end
    return setmetatable({ entries = entries, rolls = opts.rolls or 1, unique = opts.unique == true, guaranteed = opts.guaranteed or {} }, Loot)
end

function Loot:Roll(rng)
    rng = rng or shared
    local out, taken = {}, {}
    local function add(entry)
        local count = rng:Int(entry.min or 1, entry.max or entry.min or 1)
        if count > 0 then out[#out + 1] = { item = entry.item, count = count } end
    end
    for _, entry in ipairs(self.guaranteed) do add(entry) end
    for _ = 1, self.rolls do
        local pool = self.entries
        if self.unique then
            pool = {}
            for _, entry in ipairs(self.entries) do
                if not taken[entry] then pool[#pool + 1] = entry end
            end
        end
        local entry = rng:Weighted(pool)
        if not entry then break end
        taken[entry] = true
        if entry.item ~= false then add(entry) end
    end
    return out
end
