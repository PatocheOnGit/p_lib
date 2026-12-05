local Files = PLib.Files or {}
PLib.Files = Files

local MAX_READ = 8 * 1024 * 1024

function Files.Valid(path)
    return type(path) == "string" and #path <= 200 and string.find(path, "^[%w_%-]+[%w_%-/%.]*%.json$") ~= nil
        and not string.find(path, "..", 1, true) and not string.find(path, "//", 1, true)
end

local function sibling(path, suffix)
    return (string.gsub(path, "%.json$", "." .. suffix .. ".json"))
end

local function ensureFolders(path)
    local folder = ""
    for part in string.gmatch(path, "([^/]+)/") do
        folder = folder .. part
        file.CreateDir(folder)
        folder = folder .. "/"
    end
end

local function move(from, to)
    if file.Rename and file.Rename(from, to, "DATA") then return true end
    local text = file.Read(from, "DATA")
    if text == nil then return false end
    file.Write(to, text)
    if file.Read(to, "DATA") ~= text then return false end
    file.Delete(from)
    return true
end

-- Atomic as far as GMod allows: the new content is written and read back in a temporary file,
-- the previous version becomes <name>.bak.json, then the temporary file takes the real name.
-- ReadJSON falls back to the backup if the main file is missing or unreadable.
function Files.WriteJSON(path, value, pretty)
    if not Files.Valid(path) then return false, "invalid path" end
    if type(value) ~= "table" then return false, "value must be a table" end
    local text = util.TableToJSON(value, pretty == true)
    if not text then return false, "could not encode" end
    ensureFolders(path)
    local tmp, bak = sibling(path, "tmp"), sibling(path, "bak")
    file.Write(tmp, text)
    if file.Read(tmp, "DATA") ~= text then
        file.Delete(tmp)
        return false, "write failed"
    end
    if file.Exists(path, "DATA") then
        file.Delete(bak)
        if not move(path, bak) then return false, "backup failed" end
    end
    if not move(tmp, path) then return false, "rename failed" end
    return true
end

local function decode(path)
    if not file.Exists(path, "DATA") then return nil end
    local text = file.Read(path, "DATA")
    if not text or #text > MAX_READ then return nil end
    return PLib.Serialize.DecodeJSON(text, { maxBytes = MAX_READ, maxDepth = 32, maxNodes = 200000 })
end

function Files.ReadJSON(path, default)
    if not Files.Valid(path) then return default, "invalid path" end
    local value = decode(path)
    if value ~= nil then return value, "main" end
    value = decode(sibling(path, "tmp")) or decode(sibling(path, "bak"))
    if value ~= nil then return value, "backup" end
    return default, "missing"
end

function Files.Delete(path)
    if not Files.Valid(path) then return false end
    file.Delete(path)
    file.Delete(sibling(path, "tmp"))
    file.Delete(sibling(path, "bak"))
    return true
end
