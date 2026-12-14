local Config = { defs = {}, order = {}, stored = {}, overrides = {}, listeners = {}, hidden = {} }
PLib.Config = Config

local Schema, Util = PLib.Schema, PLib.Util
local KEY_PATTERN = "^([%a][%w_]*)%.([%a][%w_%.]*)$"
local SECRET_WORDS = { "password", "passwd", "secret", "token", "webhook", "apikey", "api_key" }

function Config.Split(fullKey)
    return string.match(fullKey or "", KEY_PATTERN)
end

local function looksSecret(def)
    if def.type ~= "string" then return false end
    local name = string.lower(def.name)
    for _, word in ipairs(SECRET_WORDS) do
        if string.find(name, word, 1, true) then return true end
    end
    return false
end

function Config.Define(fullKey, def)
    local ns, key = Config.Split(fullKey)
    assert(ns, "Config.Define: invalid key " .. tostring(fullKey))
    Schema.Validate(def, "config " .. fullKey)
    assert(not (def.secret == true and def.replicated == true), "Config.Define: " .. fullKey .. " cannot be secret and replicated")
    local ok, normalized = Schema.Check(def, def.default)
    if not ok then error("Config '" .. fullKey .. "': invalid default (" .. normalized .. ")", 2) end
    def.key, def.namespace, def.name, def.default = fullKey, ns, key, normalized
    def.category = def.category or "general"
    -- webhook/password settings nobody flagged stay out of logs too
    def.masked = def.secret == true or looksSecret(def)
    def.withheld = def.secret == true or (def.masked and def.replicated ~= true)
    if not Config.defs[fullKey] then Config.order[#Config.order + 1] = fullKey end
    Config.defs[fullKey] = def
    return def
end

function Config.IsSecret(fullKey)
    local def = Config.defs[fullKey]
    return def ~= nil and def.masked == true
end

function Config.Display(fullKey, value)
    if Config.IsSecret(fullKey) then return value == nil and "-" or "<hidden>" end
    return util.TableToJSON({ value })
end

function Config.Get(fullKey)
    local value = Config.stored[fullKey]
    if value ~= nil then return value end
    value = Config.overrides[fullKey]
    if value ~= nil then return value end
    local def = Config.defs[fullKey]
    return def and def.default
end

function Config.IsDefault(fullKey)
    return Config.stored[fullKey] == nil and not Config.hidden[fullKey]
end

function Config.Default(fullKey)
    local value = Config.overrides[fullKey]
    if value ~= nil then return value end
    local def = Config.defs[fullKey]
    return def and def.default
end

function Config.Override(fullKey, value)
    local def = Config.defs[fullKey]
    assert(def, "Config.Override: unknown key " .. tostring(fullKey))
    local ok, normalized = Schema.Check(def, value)
    assert(ok, "Config.Override: invalid value for " .. fullKey .. " (" .. tostring(normalized) .. ")")
    local before = Config.Get(fullKey)
    Config.overrides[fullKey] = normalized
    Config.Changed(fullKey, before)
end

function Config.Keys(namespace)
    local list = {}
    for _, key in ipairs(Config.order) do
        if not namespace or Config.defs[key].namespace == namespace then list[#list + 1] = key end
    end
    return list
end

function Config.Namespaces()
    local seen, list = {}, {}
    for _, key in ipairs(Config.order) do
        local ns = Config.defs[key].namespace
        if not seen[ns] then
            seen[ns] = true
            list[#list + 1] = ns
        end
    end
    return list
end

function Config.OnChanged(fullKey, owner, fn)
    Config.listeners[fullKey] = Config.listeners[fullKey] or PLib.Events.New()
    Config.listeners[fullKey]:On("change", owner, fn)
end

Config.revision = 0

function Config.Changed(fullKey, before)
    local after = Config.Get(fullKey)
    if Util.Equal(after, before) then return end
    Config.revision = Config.revision + 1
    local emitter = Config.listeners[fullKey]
    if emitter then emitter:Emit("change", after, before) end
    Util.RunHook("PLib.Config.OnChanged", fullKey, after, before)
end

function Config.Snapshot(filter, forClients)
    local out, hidden = {}, {}
    for key, def in pairs(Config.defs) do
        if filter(def) then
            local value = Config.stored[key]
            if value ~= nil then
                if forClients and def.withheld then hidden[#hidden + 1] = key else out[key] = value end
            end
        end
    end
    table.sort(hidden)
    return out, hidden
end

local function store(key, value)
    local def = Config.defs[key]
    if not def then return false end
    local ok, normalized = Schema.Check(def, value)
    if not ok then return false end
    local before = Config.Get(key)
    Config.stored[key] = normalized
    Config.Changed(key, before)
    return true
end

local function clear(key)
    if Config.stored[key] == nil then return end
    local before = Config.Get(key)
    Config.stored[key] = nil
    Config.Changed(key, before)
end

function Config.Apply(values, filter, hidden)
    local seen = {}
    for key, value in pairs(values or {}) do
        local def = Config.defs[key]
        if def and filter(def) and store(key, value) then seen[key] = true end
    end
    for key, def in pairs(Config.defs) do
        if filter(def) then
            if not seen[key] then clear(key) end
            Config.hidden[key] = nil
        end
    end
    for _, key in ipairs(hidden or {}) do
        local def = Config.defs[key]
        if def and filter(def) then Config.hidden[key] = true end
    end
end

local function setHidden(key, hidden)
    if (Config.hidden[key] == true) == hidden then return end
    Config.hidden[key] = hidden or nil
    Util.RunHook("PLib.Config.OnChanged", key, Config.Get(key), Config.Get(key))
end

function Config.Patch(values, reset, hidden)
    for key, value in pairs(values or {}) do
        if store(key, value) then Config.hidden[key] = nil end
    end
    for _, key in ipairs(reset or {}) do
        clear(key)
        setHidden(key, false)
    end
    for _, key in ipairs(hidden or {}) do
        if Config.defs[key] then
            clear(key)
            setHidden(key, true)
        end
    end
end

function Config.Replicated(def)
    return def.replicated == true
end

local Prefs = { defs = {} }
PLib.Prefs = Prefs

local function encodePref(value)
    if type(value) == "boolean" then return value and "1" or "0" end
    if type(value) == "number" then return tostring(value) end
    if type(value) == "string" then return value end
    return util.TableToJSON({ v = value })
end

local function decodePref(def, text)
    if def.type == "bool" then return text == "1" end
    if def.type == "int" or def.type == "number" then return tonumber(text) end
    if def.type == "string" or def.type == "enum" then return text end
    local data = util.JSONToTable(text or "")
    return data and data.v
end

function Prefs.Define(convar, def)
    assert(type(convar) == "string" and string.find(convar, "^[%a][%w_]*$"), "Prefs.Define: invalid convar name")
    Schema.Validate(def, "pref " .. convar)
    local ok, normalized = Schema.Check(def, def.default)
    assert(ok, "Prefs.Define: invalid default for " .. convar)
    def.default, def.convar = normalized, convar
    Prefs.defs[convar] = def
    if CLIENT then
        def.object = GetConVar(convar) or CreateClientConVar(convar, encodePref(normalized), true, def.userinfo == true, def.help or "")
    end
    return def
end

function Prefs.Get(convar)
    local def = Prefs.defs[convar]
    if not def then return nil end
    if SERVER or not def.object then return def.default end
    local raw = def.object:GetString()
    if raw ~= def.cachedRaw then
        local ok, value = Schema.Check(def, decodePref(def, raw))
        if not ok then value = def.default end
        def.cachedRaw, def.cachedValue = raw, value
    end
    local value = def.cachedValue
    if type(value) == "table" then return Util.Copy(value) end
    return value
end

function Prefs.Set(convar, value)
    local def = Prefs.defs[convar]
    if not def or SERVER then return false end
    local ok, normalized = Schema.Check(def, value)
    if not ok then return false end
    def.object:SetString(encodePref(normalized))
    return true
end

function Prefs.OnChanged(convar, id, fn)
    local def = Prefs.defs[convar]
    if not def or SERVER then return end
    cvars.AddChangeCallback(convar, function()
        fn(Prefs.Get(convar))
    end, id)
end
