local Version = {}
PLib.Version = Version

function Version.Parse(text)
    if type(text) ~= "string" then return nil end
    local major, minor, patch = string.match(text, "^(%d+)%.(%d+)%.(%d+)$")
    if not major then
        major, minor = string.match(text, "^(%d+)%.(%d+)$")
        patch = "0"
    end
    if not major then
        major = string.match(text, "^(%d+)$")
        minor, patch = "0", "0"
    end
    if not major then return nil end
    return { tonumber(major), tonumber(minor), tonumber(patch) }
end

function Version.Compare(a, b)
    if type(a) == "string" then a = Version.Parse(a) end
    if type(b) == "string" then b = Version.Parse(b) end
    for i = 1, 3 do
        if a[i] ~= b[i] then return a[i] < b[i] and -1 or 1 end
    end
    return 0
end

function Version.Satisfies(version, range)
    local v = Version.Parse(version)
    if not v then return false end
    if range == nil or range == "*" or range == "" then return true end
    if type(range) ~= "string" then return false end
    local op, rest = string.match(range, "^([%^~>=<]*)%s*(.+)$")
    local target = Version.Parse(rest)
    if not target then return false end
    local cmp = Version.Compare(v, target)
    if op == "" or op == "=" then return cmp == 0 end
    if op == ">=" then return cmp >= 0 end
    if op == ">" then return cmp > 0 end
    if op == "<=" then return cmp <= 0 end
    if op == "<" then return cmp < 0 end
    if op == "~" then return cmp >= 0 and v[1] == target[1] and v[2] == target[2] end
    if op == "^" then
        if cmp < 0 or v[1] ~= target[1] then return false end
        if target[1] == 0 then return v[2] == target[2] end
        return true
    end
    return false
end
