local Schema = {}
PLib.Schema = Schema

local Util = PLib.Util
local HUGE = math.huge
local MAX_ITEMS = 1024

local validators = {}
Schema.validators = validators

local function finite(v)
    return type(v) == "number" and v == v and v ~= HUGE and v ~= -HUGE
end

local function inRange(def, v)
    if def.min and v < def.min then return false, "below minimum " .. def.min end
    if def.max and v > def.max then return false, "above maximum " .. def.max end
    return true, v
end

validators.bool = function(_, v)
    if type(v) ~= "boolean" then return false, "expected boolean" end
    return true, v
end

validators.int = function(def, v)
    if not finite(v) or v % 1 ~= 0 then return false, "expected integer" end
    return inRange(def, v)
end

validators.number = function(def, v)
    if not finite(v) then return false, "expected number" end
    return inRange(def, v)
end

validators.string = function(def, v)
    local clean
    if def.raw then
        if type(v) ~= "string" or not Util.IsUtf8(v) then return false, "expected valid UTF-8 string" end
        clean = v
    else
        clean = Util.Sanitize(v)
        if not clean then return false, "expected valid UTF-8 string" end
    end
    local length = Util.Utf8Length(clean)
    if length > (def.maxLength or 255) then return false, "too long" end
    if def.minLength and length < def.minLength then return false, "too short" end
    if def.pattern and not string.find(clean, def.pattern) then return false, "invalid format" end
    return true, clean
end

validators.enum = function(def, v)
    for _, allowed in ipairs(def.values) do
        if v == allowed then return true, v end
    end
    return false, "not an allowed value"
end

validators.list = function(def, v)
    if not Util.IsList(v) then return false, "expected list" end
    if #v > math.min(def.maxItems or 128, MAX_ITEMS) then return false, "too many items" end
    if def.minItems and #v < def.minItems then return false, "too few items" end
    local out, seen = {}, def.unique and {} or nil
    for i = 1, #v do
        local ok, normalized = Schema.Check(def.of, v[i])
        if not ok then return false, "item " .. i .. ": " .. normalized end
        if seen then
            if seen[normalized] then return false, "duplicate item " .. i end
            seen[normalized] = true
        end
        out[i] = normalized
    end
    return true, out
end

local DEFAULT_KEY = { type = "string", maxLength = 64 }

validators.map = function(def, v)
    if type(v) ~= "table" then return false, "expected map" end
    local out, count = {}, 0
    for key, value in pairs(v) do
        count = count + 1
        if count > math.min(def.maxItems or 128, MAX_ITEMS) then return false, "too many entries" end
        local okKey, cleanKey = Schema.Check(def.keys or DEFAULT_KEY, key)
        if not okKey then return false, "key " .. tostring(key) .. ": " .. cleanKey end
        local ok, normalized = Schema.Check(def.of, value)
        if not ok then return false, "entry " .. tostring(key) .. ": " .. normalized end
        out[cleanKey] = normalized
    end
    return true, out
end

validators.struct = function(def, v)
    if type(v) ~= "table" then return false, "expected object" end
    for key in pairs(v) do
        if not def.fields[key] then return false, "unknown field " .. tostring(key) end
    end
    local out = {}
    for name, field in pairs(def.fields) do
        local value = v[name]
        if value == nil then
            if field.default ~= nil then
                value = Util.Copy(field.default)
            elseif not field.optional then
                return false, "missing field " .. name
            end
        end
        if value ~= nil then
            local ok, normalized = Schema.Check(field, value)
            if not ok then return false, name .. ": " .. normalized end
            out[name] = normalized
        end
    end
    return true, out
end

validators.color = function(_, v)
    if type(v) ~= "table" then return false, "expected color" end
    local r, g, b, a = v.r, v.g, v.b, v.a == nil and 255 or v.a
    for _, c in ipairs({ r, g, b, a }) do
        if not finite(c) or c % 1 ~= 0 or c < 0 or c > 255 then return false, "invalid color channel" end
    end
    return true, Color(r, g, b, a)
end

validators.steamid = function(_, v)
    if type(v) ~= "string" then return false, "expected SteamID" end
    local sid = Util.ToSteamID64(v)
    if not sid then return false, "invalid SteamID" end
    return true, sid
end

validators.vector = function(def, v)
    local kind = type(v)
    if kind ~= "Vector" and kind ~= "table" and kind ~= "userdata" then return false, "expected vector" end
    local x, y, z = v.x or v[1], v.y or v[2], v.z or v[3]
    if not finite(x) or not finite(y) or not finite(z) then return false, "invalid vector" end
    if def.maxLength and x * x + y * y + z * z > def.maxLength * def.maxLength then return false, "vector too long" end
    return true, Vector(x, y, z)
end

function Schema.Register(name, fn)
    assert(type(name) == "string" and type(fn) == "function", "Schema.Register(name, fn)")
    validators[name] = fn
end

function Schema.Check(def, value)
    local fn = type(def) == "table" and validators[def.type]
    if not fn then return false, "unknown type " .. tostring(type(def) == "table" and def.type or def) end
    return fn(def, value)
end

function Schema.IsType(name)
    return validators[name] ~= nil
end

function Schema.Validate(def, path)
    path = path or "schema"
    assert(type(def) == "table", path .. ": definition must be a table")
    assert(validators[def.type], path .. ": unknown type " .. tostring(def.type))
    if def.type == "enum" then
        assert(type(def.values) == "table" and #def.values > 0, path .. ": enum needs values")
    elseif def.type == "list" then
        Schema.Validate(def.of, path .. "[]")
    elseif def.type == "map" then
        Schema.Validate(def.of, path .. "{}")
        if def.keys then Schema.Validate(def.keys, path .. " keys") end
    elseif def.type == "struct" then
        assert(type(def.fields) == "table", path .. ": struct needs fields")
        for name, field in pairs(def.fields) do Schema.Validate(field, path .. "." .. name) end
    end
    return true
end
