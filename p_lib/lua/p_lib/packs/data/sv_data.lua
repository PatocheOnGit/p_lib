local Data = PLib.Data or { cache = {}, chains = {} }
PLib.Data = Data

local Async, Config, Util, Storage = PLib.Async, PLib.Config, PLib.Util, PLib.Storage
local S = PLib.Self

local TABLE = "p_lib_kv"
local MAX_VALUE = 65536
local NS_PATTERN = "^[%a][%w_%.]*$"
local KEY_PATTERN = "^[%w_%.%-:]+$"

S.Storage.Define("kv", {
    columns = {
        { "ns", "text", primary = true, size = 64 },
        { "owner", "text", primary = true, size = 32 },
        { "key", "text", primary = true, size = 64 },
        { "value", "text", long = true },
        { "updated", "integer", default = 0 },
    },
    indexes = { { "ns", "owner" } },
})

local function slot(ns, owner, key)
    return ns .. "\0" .. owner .. "\0" .. key
end

local function check(ns, owner, key)
    assert(type(ns) == "string" and string.find(ns, NS_PATTERN) and #ns <= 64, "Data: invalid namespace")
    assert(type(owner) == "string" and #owner <= 32 and (owner == "" or string.find(owner, "^[%w_:]+$")), "Data: invalid owner")
    assert(type(key) == "string" and string.find(key, KEY_PATTERN) and #key <= 64, "Data: invalid key")
end

local function ownerOf(target)
    if target == nil then return "" end
    if type(target) == "string" then return target end
    if IsValid(target) and target:IsPlayer() then return target:SteamID64() or ("bot:" .. target:UserID()) end
    error("Data: invalid owner")
end

Data.OwnerOf = ownerOf

local function decode(text)
    if type(text) ~= "string" then return nil end
    local wrapped = util.JSONToTable(text)
    return type(wrapped) == "table" and wrapped.v or nil
end

-- Operations on the same key run one after the other, so Increment and Update never lose a write.
local function serial(k, fn)
    local previous = Data.chains[k] or Async.Resolve()
    local nextStep = previous:Then(fn, fn)
    Data.chains[k] = nextStep
    nextStep:Finally(function()
        if Data.chains[k] == nextStep then Data.chains[k] = nil end
    end)
    return nextStep
end

local function load(ns, owner, key)
    local k = slot(ns, owner, key)
    local cached = Data.cache[k]
    if cached ~= nil then return Async.Resolve(cached.value) end
    return Async.Promise(function(resolve, reject)
        Storage.First(TABLE, { ns = ns, owner = owner, key = key }, function(row, err)
            if err then return reject(err) end
            local value = row and decode(row.value)
            Data.cache[k] = { value = value }
            resolve(value)
        end)
    end)
end

local function store(ns, owner, key, value)
    local k = slot(ns, owner, key)
    if value == nil then
        Data.cache[k] = { value = nil }
        return Async.Promise(function(resolve, reject)
            Storage.Delete(TABLE, { ns = ns, owner = owner, key = key }, function(_, err)
                if err then reject(err) else resolve(true) end
            end)
        end)
    end
    local text = util.TableToJSON({ v = value })
    if not text then return Async.Reject("value cannot be encoded") end
    if #text > MAX_VALUE then return Async.Reject("value too large") end
    Data.cache[k] = { value = util.JSONToTable(text).v }
    return Async.Promise(function(resolve, reject)
        Storage.Upsert(TABLE, { ns = ns, owner = owner, key = key, value = text, updated = os.time() }, { "ns", "owner", "key" }, function(_, err)
            if err then reject(err) else resolve(true) end
        end)
    end)
end

function Data.Get(ns, target, key, default)
    local owner = ownerOf(target)
    check(ns, owner, key)
    return serial(slot(ns, owner, key), function() return load(ns, owner, key) end):Then(function(value)
        if value == nil then return default end
        return value
    end)
end

function Data.Set(ns, target, key, value)
    local owner = ownerOf(target)
    check(ns, owner, key)
    return serial(slot(ns, owner, key), function() return store(ns, owner, key, value) end)
end

function Data.Update(ns, target, key, fn, default)
    local owner = ownerOf(target)
    check(ns, owner, key)
    return serial(slot(ns, owner, key), function()
        return load(ns, owner, key):Then(function(current)
            if current == nil then current = default end
            local updated = fn(current)
            return store(ns, owner, key, updated):Then(function() return updated end)
        end)
    end)
end

function Data.Increment(ns, target, key, amount)
    return Data.Update(ns, target, key, function(n) return (tonumber(n) or 0) + (amount or 1) end, 0)
end

function Data.All(ns, target)
    local owner = ownerOf(target)
    check(ns, owner, "all")
    return Async.Promise(function(resolve, reject)
        Storage.Select(TABLE, { where = { ns = ns, owner = owner }, limit = Storage.MAX_LIMIT }, function(rows, err)
            if err then return reject(err) end
            local out = {}
            for _, row in ipairs(rows or {}) do out[row.key] = decode(row.value) end
            resolve(out)
        end)
    end)
end

function Data.Forget(owner)
    local marker = "\0" .. owner .. "\0"
    for k in pairs(Data.cache) do
        if string.find(k, marker, 1, true) then Data.cache[k] = nil end
    end
end

hook.Add("PlayerDisconnected", "PLib.Data", function(ply)
    local owner = ply:SteamID64()
    if owner then timer.Simple(5, function() Data.Forget(owner) end) end
end)

local function scoped(ns, target)
    return {
        Get = function(key, default) return Data.Get(ns, target, key, default) end,
        Set = function(key, value) return Data.Set(ns, target, key, value) end,
        Delete = function(key) return Data.Set(ns, target, key, nil) end,
        Update = function(key, fn, default) return Data.Update(ns, target, key, fn, default) end,
        Increment = function(key, amount) return Data.Increment(ns, target, key, amount) end,
        All = function() return Data.All(ns, target) end,
    }
end

Data.Scoped = scoped

PLib.Addons.Extend(function(A)
    local global = scoped(A.id, nil)
    global.Player = function(target) return scoped(A.id, ownerOf(target)) end
    global.File = function(name) return "p_lib/addons/" .. A.id .. "/" .. name .. ".json" end
    A.Data = global
end)

local EXPORTS = "p_lib/exports/"

function Data.ExportConfig(ns)
    local values = {}
    for _, key in ipairs(Config.Keys(ns)) do
        if not Config.IsDefault(key) then values[key] = Config.Get(key) end
    end
    local path = EXPORTS .. ns .. ".json"
    local ok, err = PLib.Files.WriteJSON(path, { namespace = ns, exported = os.time(), version = PLib.VERSION, values = values }, true)
    return ok, ok and path or err, Util.Count(values)
end

function Data.ImportConfig(ns, actor)
    local path = EXPORTS .. ns .. ".json"
    local content = PLib.Files.ReadJSON(path)
    if type(content) ~= "table" or type(content.values) ~= "table" or content.namespace ~= ns then return false, "missing or invalid file " .. path end
    local applied, refused = 0, {}
    Storage.Batch(function()
        for key, value in pairs(content.values) do
            local owned = Config.defs[key] and string.sub(key, 1, #ns + 1) == ns .. "."
            if owned and Config.Set(key, value, actor) then applied = applied + 1 else refused[#refused + 1] = key end
        end
    end)
    table.sort(refused)
    return true, applied, refused
end

local function canEditNamespace(actor, ns)
    return PLib.Perm.Has(actor, ns .. ".config")
end

S.Commands.Add("config_export", {
    help = "commands.help.config_export",
    args = { { "namespace", "string", max = 64 } },
    run = function(ctx, args)
        if not string.find(args.namespace, NS_PATTERN) or not canEditNamespace(ctx.actor, args.namespace) then return ctx:Reply("config.unknown_key", { key = args.namespace }, PLib.NOTIFY_ERROR) end
        local ok, path, count = Data.ExportConfig(args.namespace)
        if not ok then return ctx:Print("export failed: " .. tostring(path)) end
        ctx:Reply("data.exported", { n = count, path = "data/" .. path })
    end,
})

S.Commands.Add("config_import", {
    help = "commands.help.config_import",
    args = { { "namespace", "string", max = 64 } },
    run = function(ctx, args)
        if not string.find(args.namespace, NS_PATTERN) or not canEditNamespace(ctx.actor, args.namespace) then return ctx:Reply("config.unknown_key", { key = args.namespace }, PLib.NOTIFY_ERROR) end
        local ok, applied, refused = Data.ImportConfig(args.namespace, ctx.actor)
        if not ok then return ctx:Print("import failed: " .. tostring(applied)) end
        ctx:Reply("data.imported", { n = applied })
        if #refused > 0 then ctx:Print("refused: " .. table.concat(refused, ", ")) end
    end,
})
