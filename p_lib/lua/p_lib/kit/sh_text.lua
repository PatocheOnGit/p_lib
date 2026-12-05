local Text = {}
PLib.Text = Text

local Util = PLib.Util
local byte, char, sub, gsub, find, lower, upper = string.byte, string.char, string.sub, string.gsub, string.find, string.lower, string.upper
local floor, min = math.floor, math.min
local sequenceSize = Util.Utf8SequenceSize

local function decode(s, i, n)
    local size = sequenceSize(s, i, n)
    if not size then return 0xFFFD, 1 end
    local c = byte(s, i)
    if size == 1 then return c, 1 end
    if size == 2 then return (c - 0xC0) * 64 + (byte(s, i + 1) - 0x80), 2 end
    if size == 3 then return ((c - 0xE0) * 64 + (byte(s, i + 1) - 0x80)) * 64 + (byte(s, i + 2) - 0x80), 3 end
    return (((c - 0xF0) * 64 + (byte(s, i + 1) - 0x80)) * 64 + (byte(s, i + 2) - 0x80)) * 64 + (byte(s, i + 3) - 0x80), 4
end

local function encode(cp)
    if cp < 0x80 then return char(cp) end
    if cp < 0x800 then return char(0xC0 + floor(cp / 64), 0x80 + cp % 64) end
    if cp < 0x10000 then return char(0xE0 + floor(cp / 4096), 0x80 + floor(cp / 64) % 64, 0x80 + cp % 64) end
    return char(0xF0 + floor(cp / 262144), 0x80 + floor(cp / 4096) % 64, 0x80 + floor(cp / 64) % 64, 0x80 + cp % 64)
end

Text.Encode = encode

function Text.Codes(s)
    local i, n = 1, #s
    return function()
        if i > n then return nil end
        local pos = i
        local cp, size = decode(s, i, n)
        i = i + size
        return pos, cp
    end
end

function Text.ToCodes(s)
    local out = {}
    for _, cp in Text.Codes(s) do out[#out + 1] = cp end
    return out
end

function Text.FromCodes(codes)
    local parts = {}
    for i = 1, #codes do parts[i] = encode(codes[i]) end
    return table.concat(parts)
end

function Text.Length(s)
    local n = 0
    for _ in Text.Codes(s) do n = n + 1 end
    return n
end

function Text.Sub(s, i, j)
    local codes = Text.ToCodes(s)
    local n = #codes
    i = i or 1
    j = j or n
    if i < 0 then i = n + i + 1 end
    if j < 0 then j = n + j + 1 end
    if i < 1 then i = 1 end
    if j > n then j = n end
    local out = {}
    for k = i, j do out[#out + 1] = encode(codes[k]) end
    return table.concat(out)
end

local toLower, toUpper = {}, {}

local function pair(upperCp, lowerCp)
    toLower[upperCp] = lowerCp
    toUpper[lowerCp] = upperCp
end

for cp = 0xC0, 0xDE do
    if cp ~= 0xD7 then pair(cp, cp + 32) end
end
pair(0x178, 0xFF)
for cp = 0x100, 0x137, 2 do pair(cp, cp + 1) end
for cp = 0x139, 0x148, 2 do pair(cp, cp + 1) end
for cp = 0x14A, 0x177, 2 do pair(cp, cp + 1) end
for cp = 0x179, 0x17E, 2 do pair(cp, cp + 1) end
for cp = 0x391, 0x3A9 do
    if cp ~= 0x3A2 then pair(cp, cp + 32) end
end
for cp = 0x400, 0x40F do pair(cp, cp + 80) end
for cp = 0x410, 0x42F do pair(cp, cp + 32) end

local function mapCase(s, map, ascii)
    if not find(s, "[\128-\255]") then return ascii(s) end
    local parts = {}
    for _, cp in Text.Codes(s) do
        if cp < 128 then
            parts[#parts + 1] = ascii(char(cp))
        else
            parts[#parts + 1] = encode(map[cp] or cp)
        end
    end
    return table.concat(parts)
end

function Text.Lower(s) return mapCase(s, toLower, lower) end
function Text.Upper(s) return mapCase(s, toUpper, upper) end

local FOLD = {}
local FOLD_RANGES = {
    { 0xC0, 0xC5, "a" }, { 0xC6, 0xC6, "ae" }, { 0xC7, 0xC7, "c" }, { 0xC8, 0xCB, "e" }, { 0xCC, 0xCF, "i" },
    { 0xD0, 0xD0, "d" }, { 0xD1, 0xD1, "n" }, { 0xD2, 0xD6, "o" }, { 0xD8, 0xD8, "o" }, { 0xD9, 0xDC, "u" },
    { 0xDD, 0xDD, "y" }, { 0xDE, 0xDE, "th" }, { 0xDF, 0xDF, "ss" },
    { 0xE0, 0xE5, "a" }, { 0xE6, 0xE6, "ae" }, { 0xE7, 0xE7, "c" }, { 0xE8, 0xEB, "e" }, { 0xEC, 0xEF, "i" },
    { 0xF0, 0xF0, "d" }, { 0xF1, 0xF1, "n" }, { 0xF2, 0xF6, "o" }, { 0xF8, 0xF8, "o" }, { 0xF9, 0xFC, "u" },
    { 0xFD, 0xFD, "y" }, { 0xFE, 0xFE, "th" }, { 0xFF, 0xFF, "y" },
    { 0x100, 0x105, "a" }, { 0x106, 0x10D, "c" }, { 0x10E, 0x111, "d" }, { 0x112, 0x11B, "e" }, { 0x11C, 0x123, "g" },
    { 0x124, 0x127, "h" }, { 0x128, 0x131, "i" }, { 0x132, 0x133, "ij" }, { 0x134, 0x135, "j" }, { 0x136, 0x138, "k" },
    { 0x139, 0x142, "l" }, { 0x143, 0x14B, "n" }, { 0x14C, 0x151, "o" }, { 0x152, 0x153, "oe" }, { 0x154, 0x159, "r" },
    { 0x15A, 0x161, "s" }, { 0x162, 0x167, "t" }, { 0x168, 0x173, "u" }, { 0x174, 0x175, "w" }, { 0x176, 0x178, "y" },
    { 0x179, 0x17E, "z" }, { 0x17F, 0x17F, "s" },
}
for _, range in ipairs(FOLD_RANGES) do
    for cp = range[1], range[2] do FOLD[cp] = range[3] end
end

function Text.Fold(s)
    s = Text.Lower(s)
    if not find(s, "[\128-\255]") then return s end
    local parts = {}
    for _, cp in Text.Codes(s) do
        parts[#parts + 1] = FOLD[cp] or encode(cp)
    end
    return table.concat(parts)
end

function Text.Fuzzy(query, candidate)
    local q, c = Text.ToCodes(Text.Fold(query)), Text.ToCodes(Text.Fold(candidate))
    if #q == 0 then return 0 end
    local score, qi, streak, previous = 0, 1, 0, 0
    for ci = 1, #c do
        if qi > #q then break end
        if c[ci] == q[qi] then
            local bonus = 1
            if ci == 1 then
                bonus = bonus + 8
            else
                local before = c[ci - 1]
                if before == 32 or before == 45 or before == 95 or before == 46 or before == 47 then bonus = bonus + 6 end
            end
            if previous == ci - 1 and previous > 0 then
                streak = streak + 1
                bonus = bonus + streak * 3
            else
                streak = 0
            end
            score = score + bonus
            previous = ci
            qi = qi + 1
        end
    end
    if qi <= #q then return nil end
    return score - (#c - #q) * 0.1
end

function Text.FuzzySearch(query, list, getText, limit)
    local results = {}
    for i, item in ipairs(list) do
        local score = Text.Fuzzy(query, getText and getText(item) or item)
        if score then results[#results + 1] = { item = item, score = score, index = i } end
    end
    table.sort(results, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return a.index < b.index
    end)
    local out = {}
    for i = 1, min(#results, limit or #results) do out[i] = results[i].item end
    return out
end

function Text.Levenshtein(a, b, maxDistance)
    local x, y = Text.ToCodes(a), Text.ToCodes(b)
    local n, m = #x, #y
    if maxDistance and math.abs(n - m) > maxDistance then return nil end
    if n == 0 then return m end
    if m == 0 then return n end
    local prev, cur = {}, {}
    for j = 0, m do prev[j] = j end
    for i = 1, n do
        cur[0] = i
        local best = i
        for j = 1, m do
            local cost = x[i] == y[j] and 0 or 1
            local v = min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
            cur[j] = v
            if v < best then best = v end
        end
        if maxDistance and best > maxDistance then return nil end
        prev, cur = cur, prev
    end
    local d = prev[m]
    if maxDistance and d > maxDistance then return nil end
    return d
end

function Text.Closest(word, candidates, maxDistance)
    local folded = Text.Fold(word)
    local best, bestDistance
    for _, candidate in ipairs(candidates) do
        local d = Text.Levenshtein(folded, Text.Fold(candidate), maxDistance or 3)
        if d and (not bestDistance or d < bestDistance) then
            best, bestDistance = candidate, d
        end
    end
    return best, bestDistance
end

local HTML = { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ["\""] = "&quot;", ["'"] = "&#39;" }

function Text.EscapeHTML(s)
    return (gsub(tostring(s), "[&<>\"']", HTML))
end

function Text.EscapePattern(s)
    return Util.EscapePattern(s)
end

function Text.EscapeLike(s)
    return (gsub(s, "[\\%%_]", "\\%0"))
end

function Text.Slug(s, maxLength)
    s = gsub(Text.Fold(s), "[^%w]+", "-")
    s = gsub(gsub(s, "^%-+", ""), "%-+$", "")
    if maxLength and #s > maxLength then s = gsub(sub(s, 1, maxLength), "%-+$", "") end
    return s
end

function Text.Truncate(s, maxChars, ellipsis)
    ellipsis = ellipsis or "\226\128\166"
    if Text.Length(s) <= maxChars then return s end
    return Util.Utf8Truncate(s, math.max(0, maxChars - Text.Length(ellipsis))) .. ellipsis
end

function Text.Split(s, separator, plain)
    local out, start = {}, 1
    if separator == "" then
        for _, cp in Text.Codes(s) do out[#out + 1] = encode(cp) end
        return out
    end
    while true do
        local a, b = find(s, separator, start, plain ~= false)
        if not a then
            out[#out + 1] = sub(s, start)
            return out
        end
        out[#out + 1] = sub(s, start, a - 1)
        start = b + 1
    end
end

function Text.StartsWith(s, prefix) return sub(s, 1, #prefix) == prefix end
function Text.EndsWith(s, suffix) return suffix == "" or sub(s, -#suffix) == suffix end
