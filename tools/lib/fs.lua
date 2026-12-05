local fs = {}

local WINDOWS = package.config:sub(1, 1) == "\\"
local cache = {}

local function lines(command)
    local out = {}
    local handle = io.popen(command)
    if not handle then return out end
    for line in handle:lines() do
        line = line:gsub("\r$", "")
        if line ~= "" then out[#out + 1] = line end
    end
    handle:close()
    return out
end

local function native(path)
    if WINDOWS then return (path:gsub("/", "\\")) end
    return path
end

function fs.list(dir)
    dir = dir:gsub("[/\\]+$", "")
    if cache[dir] then return cache[dir].files, cache[dir].dirs end
    local files, dirs = {}, {}
    if WINDOWS then
        files = lines('dir /b /a-d "' .. native(dir) .. '" 2>nul')
        dirs = lines('dir /b /ad "' .. native(dir) .. '" 2>nul')
    else
        for _, name in ipairs(lines('ls -1p "' .. dir .. '" 2>/dev/null')) do
            if name:sub(-1) == "/" then dirs[#dirs + 1] = name:sub(1, -2) else files[#files + 1] = name end
        end
    end
    table.sort(files)
    table.sort(dirs)
    cache[dir] = { files = files, dirs = dirs }
    return files, dirs
end

function fs.exists(path)
    local handle = io.open(path, "rb")
    if handle then
        handle:close()
        return true
    end
    return false
end

function fs.isdir(path)
    local parent, name = path:gsub("[/\\]+$", ""):match("^(.*)[/\\]([^/\\]+)$")
    if not parent then parent, name = ".", path end
    local _, dirs = fs.list(parent)
    for _, d in ipairs(dirs) do
        if d == name then return true end
    end
    return false
end

function fs.read(path)
    local handle = io.open(path, "rb")
    if not handle then return nil end
    local data = handle:read("*a")
    handle:close()
    return data
end

function fs.write(path, data)
    local handle = assert(io.open(path, "wb"))
    handle:write(data)
    handle:close()
end

function fs.walk(dir, out)
    out = out or {}
    local files, dirs = fs.list(dir)
    for _, f in ipairs(files) do out[#out + 1] = dir .. "/" .. f end
    for _, d in ipairs(dirs) do fs.walk(dir .. "/" .. d, out) end
    return out
end

function fs.glob(pattern)
    local escaped = pattern:gsub("[%^%$%(%)%%%.%[%]%+%-]", "%%%0"):gsub("%*", ".*"):gsub("%?", ".")
    return "^" .. escaped .. "$"
end

function fs.clearCache()
    cache = {}
end

return fs
