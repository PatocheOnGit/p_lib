local Serialize = {}
PLib.Serialize = Serialize

local Util = PLib.Util
local byte, char, sub, format, gsub, concat = string.byte, string.char, string.sub, string.format, string.gsub, table.concat
local floor, huge = math.floor, math.huge
local band, bxor, rshift, lshift, bor = bit.band, bit.bxor, bit.rshift, bit.lshift, bit.bor

local OBJECT_MARK = {}

function Serialize.Object(t)
    t = t or {}
    return setmetatable(t, { __plib_object = OBJECT_MARK })
end

local function isObject(t)
    local mt = getmetatable(t)
    return mt and mt.__plib_object == OBJECT_MARK
end

local JS_ESCAPES = {
    ["\""] = "\\\"", ["\\"] = "\\\\", ["<"] = "\\u003c", [">"] = "\\u003e", ["&"] = "\\u0026",
    ["\b"] = "\\b", ["\f"] = "\\f", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t",
}

local function escapeString(s)
    if not Util.IsUtf8(s) then error("invalid UTF-8 string", 0) end
    s = gsub(s, "[%c\"\\<>&]", function(c)
        return JS_ESCAPES[c] or format("\\u%04x", byte(c))
    end)
    s = gsub(s, "\226\128\168", "\\u2028")
    s = gsub(s, "\226\128\169", "\\u2029")
    return "\"" .. s .. "\""
end

local function encodeNumber(n)
    if n ~= n or n == huge or n == -huge then error("non-finite number", 0) end
    if n % 1 == 0 and n > -9007199254740992 and n < 9007199254740992 then return format("%d", n) end
    return format("%.17g", n)
end

local encodeValue

local function encodeTable(t, depth, seen, out)
    if seen[t] then error("cycle detected", 0) end
    if depth > 32 then error("too deep", 0) end
    seen[t] = true
    local n = #t
    local list = not isObject(t) and Util.IsList(t)
    if list then
        out[#out + 1] = "["
        for i = 1, n do
            if i > 1 then out[#out + 1] = "," end
            encodeValue(t[i], depth + 1, seen, out)
        end
        out[#out + 1] = "]"
    else
        local keys = {}
        for k in pairs(t) do
            local kt = type(k)
            if kt ~= "string" and kt ~= "number" then error("unsupported key type " .. kt, 0) end
            keys[#keys + 1] = k
        end
        table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
        out[#out + 1] = "{"
        for i, k in ipairs(keys) do
            if i > 1 then out[#out + 1] = "," end
            out[#out + 1] = escapeString(type(k) == "number" and encodeNumber(k) or k)
            out[#out + 1] = ":"
            encodeValue(t[k], depth + 1, seen, out)
        end
        out[#out + 1] = "}"
    end
    seen[t] = nil
end

encodeValue = function(v, depth, seen, out)
    local kind = type(v)
    if kind == "nil" then
        out[#out + 1] = "null"
    elseif kind == "boolean" then
        out[#out + 1] = v and "true" or "false"
    elseif kind == "number" then
        out[#out + 1] = encodeNumber(v)
    elseif kind == "string" then
        out[#out + 1] = escapeString(v)
    elseif kind == "table" then
        encodeTable(v, depth, seen, out)
    else
        error("unsupported type " .. kind, 0)
    end
end

function Serialize.ToJS(value)
    local out = {}
    local ok, err = pcall(encodeValue, value, 0, {}, out)
    if not ok then return nil, err end
    return concat(out)
end

local function measure(value, depth, limits, state)
    if type(value) ~= "table" then return true end
    if depth > limits.maxDepth then return false, "too deep" end
    for k, v in pairs(value) do
        state.nodes = state.nodes + 1
        if state.nodes > limits.maxNodes then return false, "too many nodes" end
        local ok, err = measure(v, depth + 1, limits, state)
        if not ok then return false, err end
    end
    return true
end

function Serialize.DecodeJSON(text, limits)
    limits = limits or {}
    local maxBytes = limits.maxBytes or 65536
    if type(text) ~= "string" then return nil, "not a string" end
    if #text > maxBytes then return nil, "too large" end
    local data = util.JSONToTable(text)
    if type(data) ~= "table" then return nil, "invalid JSON" end
    local ok, err = measure(data, 1, { maxDepth = limits.maxDepth or 16, maxNodes = limits.maxNodes or 10000 }, { nodes = 0 })
    if not ok then return nil, err end
    return data
end

function Serialize.EncodeJSON(value, pretty)
    return util.TableToJSON(value, pretty)
end

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64_INDEX = {}
for i = 1, 64 do B64_INDEX[byte(B64, i)] = i - 1 end

function Serialize.Base64Encode(s)
    local out = {}
    for i = 1, #s, 3 do
        local a, b, c = byte(s, i, i + 2)
        local n = a * 65536 + (b or 0) * 256 + (c or 0)
        local c1, c2, c3, c4 = floor(n / 262144) % 64, floor(n / 4096) % 64, floor(n / 64) % 64, n % 64
        out[#out + 1] = sub(B64, c1 + 1, c1 + 1) .. sub(B64, c2 + 1, c2 + 1)
            .. (b and sub(B64, c3 + 1, c3 + 1) or "=") .. (c and sub(B64, c4 + 1, c4 + 1) or "=")
    end
    return concat(out)
end

function Serialize.Base64Decode(s)
    if type(s) ~= "string" then return nil end
    s = gsub(s, "%s", "")
    if #s % 4 ~= 0 then return nil end
    local out = {}
    for i = 1, #s, 4 do
        local values, pad = {}, 0
        for j = 0, 3 do
            local c = byte(s, i + j)
            if c == 61 then
                if i + 4 <= #s or j < 2 then return nil end
                pad = pad + 1
                values[j + 1] = 0
            else
                if pad > 0 then return nil end
                local v = B64_INDEX[c]
                if not v then return nil end
                values[j + 1] = v
            end
        end
        local n = ((values[1] * 64 + values[2]) * 64 + values[3]) * 64 + values[4]
        local a, b, c = floor(n / 65536), floor(n / 256) % 256, n % 256
        if pad == 0 then
            out[#out + 1] = char(a, b, c)
        elseif pad == 1 then
            out[#out + 1] = char(a, b)
        else
            out[#out + 1] = char(a)
        end
    end
    return concat(out)
end

local CRC_TABLE = {}
for i = 0, 255 do
    local c = i
    for _ = 1, 8 do
        if band(c, 1) == 1 then
            c = bxor(rshift(c, 1), 0xEDB88320)
        else
            c = rshift(c, 1)
        end
    end
    CRC_TABLE[i] = c
end

function Serialize.CRC32(s)
    local crc = bit.bnot(0)
    for i = 1, #s do
        crc = bxor(rshift(crc, 8), CRC_TABLE[band(bxor(crc, byte(s, i)), 0xFF)])
    end
    crc = bit.bnot(crc)
    if crc < 0 then crc = crc + 4294967296 end
    return crc
end

function Serialize.Hex(s)
    return (gsub(s, ".", function(c) return format("%02x", byte(c)) end))
end

function Serialize.SHA256(s)
    if util and util.SHA256 then return util.SHA256(s) end
    return nil
end
