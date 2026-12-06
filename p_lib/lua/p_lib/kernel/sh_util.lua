local Util = {}
PLib.Util = Util

local byte, sub, find, gsub, match, lower = string.byte, string.sub, string.find, string.gsub, string.match, string.lower

local function sequenceSize(s, i, n)
    local c = byte(s, i)
    local size
    if c < 0x80 then
        return 1
    elseif c >= 0xC2 and c <= 0xDF then
        size = 2
    elseif c >= 0xE0 and c <= 0xEF then
        size = 3
    elseif c >= 0xF0 and c <= 0xF4 then
        size = 4
    else
        return nil
    end
    if i + size - 1 > n then return nil end
    for j = i + 1, i + size - 1 do
        local cc = byte(s, j)
        if cc < 0x80 or cc > 0xBF then return nil end
    end
    local c2 = byte(s, i + 1)
    if size == 3 and ((c == 0xE0 and c2 < 0xA0) or (c == 0xED and c2 > 0x9F)) then return nil end
    if size == 4 and ((c == 0xF0 and c2 < 0x90) or (c == 0xF4 and c2 > 0x8F)) then return nil end
    return size
end

Util.Utf8SequenceSize = sequenceSize

function Util.IsUtf8(s)
    if type(s) ~= "string" then return false end
    local i, n = 1, #s
    while i <= n do
        local size = sequenceSize(s, i, n)
        if not size then return false end
        i = i + size
    end
    return true
end

function Util.Utf8Length(s)
    local len, i, n = 0, 1, #s
    while i <= n do
        local size = sequenceSize(s, i, n)
        if not size then return nil end
        len = len + 1
        i = i + size
    end
    return len
end

function Util.Utf8Truncate(s, maxChars)
    local count, i, n = 0, 1, #s
    while i <= n do
        if count == maxChars then return sub(s, 1, i - 1) end
        i = i + (sequenceSize(s, i, n) or 1)
        count = count + 1
    end
    return s
end

-- Binary module suffix of this realm: win32, win64, linux, linux64 or osx64 (osx has no 32-bit build).
function Util.Platform()
    local arch = jit and jit.arch or "x86"
    local is64 = arch == "x64" or arch == "arm64"
    if system and system.IsWindows and system.IsWindows() then return is64 and "win64" or "win32" end
    if system and system.IsOSX and system.IsOSX() then return "osx64" end
    return is64 and "linux64" or "linux"
end

-- File name GMod looks for in garrysmod/lua/bin for require(name) on this realm and platform.
function Util.BinaryModule(name)
    return (SERVER and "gmsv_" or "gmcl_") .. name .. "_" .. Util.Platform() .. ".dll"
end

function Util.Trim(s)
    return match(s, "^%s*(.-)%s*$")
end

function Util.Sanitize(s, maxChars)
    if type(s) ~= "string" or not Util.Utf8Length(s) then return nil end
    s = gsub(s, "[%z\1-\31\127]", "")
    s = gsub(s, "\226\128[\139-\143\170-\174]", "")
    s = gsub(s, "\226\129[\160\166-\169]", "")
    s = gsub(s, "\239\187\191", "")
    s = Util.Trim(s)
    if maxChars then s = Util.Utf8Truncate(s, maxChars) end
    return s
end

function Util.Format(template, args)
    if not args then return template end
    return (gsub(template, "{([%w_]+)}", function(key)
        local value = args[key]
        if value == nil then return "{" .. key .. "}" end
        return tostring(value)
    end))
end

function Util.IsList(t)
    if type(t) ~= "table" then return false end
    local n = #t
    for k in pairs(t) do
        if type(k) ~= "number" or k < 1 or k > n or k % 1 ~= 0 then return false end
    end
    return true
end

function Util.Copy(value, seen)
    if type(value) ~= "table" then return value end
    seen = seen or {}
    if seen[value] then return seen[value] end
    local out = {}
    seen[value] = out
    for k, v in pairs(value) do out[Util.Copy(k, seen)] = Util.Copy(v, seen) end
    return setmetatable(out, getmetatable(value))
end

function Util.Equal(a, b)
    if a == b then return true end
    if type(a) ~= "table" or type(b) ~= "table" then return false end
    for k, v in pairs(a) do
        if not Util.Equal(v, b[k]) then return false end
    end
    for k in pairs(b) do
        if a[k] == nil then return false end
    end
    return true
end

function Util.SortedKeys(t)
    local keys = {}
    for k in pairs(t) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    return keys
end

function Util.Count(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end

local patternCache = {}

function Util.GlobToPattern(glob)
    local cached = patternCache[glob]
    if cached then return cached end
    local pattern = "^" .. gsub(gsub(glob, "[%^%$%(%)%%%.%[%]%+%-%?]", "%%%0"), "%*", ".*") .. "$"
    patternCache[glob] = pattern
    return pattern
end

function Util.MatchAny(value, globs)
    if type(value) ~= "string" then return false end
    value = lower(value)
    for _, glob in ipairs(globs or {}) do
        if find(value, Util.GlobToPattern(lower(glob))) then return true end
    end
    return false
end

function Util.EscapePattern(s)
    return (gsub(s, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
end

function Util.Identity(subject)
    if subject ~= PLib.Console and IsValid(subject) and subject:IsPlayer() then
        return subject:SteamID64() or "BOT", subject:Nick()
    end
    return "CONSOLE", "Console"
end

function Util.Date(timestamp)
    timestamp = tonumber(timestamp)
    if not timestamp or timestamp <= 0 then return "-" end
    return os.date("%Y-%m-%d %H:%M", timestamp)
end

function Util.IsSteamID64(text)
    return type(text) == "string" and #text == 17 and find(text, "^7656119%d+$") ~= nil
end

function Util.ToSteamID64(text)
    text = Util.Trim(tostring(text or ""))
    if Util.IsSteamID64(text) then return text end
    local upper = string.upper(text)
    if find(upper, "^STEAM_[0-5]:[01]:%d+$") then
        local sid64 = util.SteamIDTo64(upper)
        if sid64 and sid64 ~= "0" then return sid64 end
    end
end

function Util.SplitArgs(text)
    local args, i, n = {}, 1, #text
    while i <= n do
        local c = sub(text, i, i)
        if c == "\"" then
            local close = find(text, "\"", i + 1, true) or (n + 1)
            args[#args + 1] = sub(text, i + 1, close - 1)
            i = close + 1
        elseif find(c, "%s") then
            i = i + 1
        else
            local stop = find(text, "%s", i) or (n + 1)
            args[#args + 1] = sub(text, i, stop - 1)
            i = stop
        end
    end
    return args
end

function Util.Protect(label, fn, ...)
    local ok, a, b, c = xpcall(fn, debug.traceback, ...)
    if not ok then
        PLib.Log.Error("%s failed: %s", label, tostring(a))
        return false
    end
    return true, a, b, c
end

function Util.RunHook(event, ...)
    local ok, a, b, c = xpcall(hook.Run, debug.traceback, event, ...)
    if not ok then
        PLib.Log.Error("a %s hook failed: %s", event, tostring(a))
        return nil
    end
    return a, b, c
end
