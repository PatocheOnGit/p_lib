local json = {}

local ESCAPES = { ['"'] = '\\"', ["\\"] = "\\\\", ["\b"] = "\\b", ["\f"] = "\\f", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }

local function isArray(t)
    local n = #t
    for k in pairs(t) do
        if type(k) ~= "number" or k < 1 or k > n or k % 1 ~= 0 then return false end
    end
    return true
end

local function encode(value, out)
    local kind = type(value)
    if value == nil then
        out[#out + 1] = "null"
    elseif kind == "boolean" then
        out[#out + 1] = tostring(value)
    elseif kind == "number" then
        if value ~= value or value == math.huge or value == -math.huge then
            out[#out + 1] = "null"
        elseif value % 1 == 0 and math.abs(value) < 1e15 then
            out[#out + 1] = string.format("%d", value)
        else
            out[#out + 1] = string.format("%.17g", value)
        end
    elseif kind == "string" then
        out[#out + 1] = '"' .. value:gsub('[%c"\\]', function(c)
            return ESCAPES[c] or string.format("\\u%04x", c:byte())
        end) .. '"'
    elseif kind == "table" then
        if isArray(value) then
            out[#out + 1] = "["
            for i = 1, #value do
                if i > 1 then out[#out + 1] = "," end
                encode(value[i], out)
            end
            out[#out + 1] = "]"
        else
            local keys = {}
            for k in pairs(value) do keys[#keys + 1] = k end
            table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
            out[#out + 1] = "{"
            for i, k in ipairs(keys) do
                if i > 1 then out[#out + 1] = "," end
                encode(tostring(k), out)
                out[#out + 1] = ":"
                encode(value[k], out)
            end
            out[#out + 1] = "}"
        end
    else
        error("cannot encode " .. kind)
    end
end

function json.encode(value)
    local out = {}
    encode(value, out)
    return table.concat(out)
end

local function decoder(s)
    local pos = 1

    local function skip()
        pos = s:find("[^ \t\r\n]", pos) or #s + 1
    end

    local parseValue

    local function parseString()
        local out = {}
        pos = pos + 1
        while true do
            local c = s:sub(pos, pos)
            if c == "" then error("unterminated string") end
            if c == '"' then
                pos = pos + 1
                return table.concat(out)
            end
            if c == "\\" then
                local e = s:sub(pos + 1, pos + 1)
                local map = { b = "\b", f = "\f", n = "\n", r = "\r", t = "\t", ['"'] = '"', ["\\"] = "\\", ["/"] = "/" }
                if map[e] then
                    out[#out + 1] = map[e]
                    pos = pos + 2
                elseif e == "u" then
                    local code = tonumber(s:sub(pos + 2, pos + 5), 16)
                    if not code then error("bad unicode escape") end
                    if code < 0x80 then
                        out[#out + 1] = string.char(code)
                    elseif code < 0x800 then
                        out[#out + 1] = string.char(0xC0 + math.floor(code / 64), 0x80 + code % 64)
                    else
                        out[#out + 1] = string.char(0xE0 + math.floor(code / 4096), 0x80 + math.floor(code / 64) % 64, 0x80 + code % 64)
                    end
                    pos = pos + 6
                else
                    error("bad escape")
                end
            else
                out[#out + 1] = c
                pos = pos + 1
            end
        end
    end

    local function parseNumber()
        local text = s:match("^-?%d+%.?%d*[eE]?[-+]?%d*", pos)
        if not text or text == "" then error("bad number") end
        pos = pos + #text
        return tonumber(text)
    end

    local function parseArray()
        local out = {}
        pos = pos + 1
        skip()
        if s:sub(pos, pos) == "]" then
            pos = pos + 1
            return out
        end
        while true do
            out[#out + 1] = parseValue()
            skip()
            local c = s:sub(pos, pos)
            pos = pos + 1
            if c == "]" then return out end
            if c ~= "," then error("expected , or ]") end
        end
    end

    local function parseObject()
        local out = {}
        pos = pos + 1
        skip()
        if s:sub(pos, pos) == "}" then
            pos = pos + 1
            return out
        end
        while true do
            skip()
            if s:sub(pos, pos) ~= '"' then error("expected key") end
            local key = parseString()
            skip()
            if s:sub(pos, pos) ~= ":" then error("expected :") end
            pos = pos + 1
            out[key] = parseValue()
            skip()
            local c = s:sub(pos, pos)
            pos = pos + 1
            if c == "}" then return out end
            if c ~= "," then error("expected , or }") end
        end
    end

    parseValue = function()
        skip()
        local c = s:sub(pos, pos)
        if c == "{" then return parseObject() end
        if c == "[" then return parseArray() end
        if c == '"' then return parseString() end
        if s:sub(pos, pos + 3) == "true" then pos = pos + 4 return true end
        if s:sub(pos, pos + 4) == "false" then pos = pos + 5 return false end
        if s:sub(pos, pos + 3) == "null" then pos = pos + 4 return nil end
        return parseNumber()
    end

    return function()
        local value = parseValue()
        skip()
        if pos <= #s then error("trailing data") end
        return value
    end
end

function json.decode(s)
    if type(s) ~= "string" then return nil end
    local ok, value = pcall(decoder(s))
    if not ok then return nil end
    return value
end

return json
