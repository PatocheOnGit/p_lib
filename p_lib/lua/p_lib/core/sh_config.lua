local Config = { defs = {}, order = {}, stored = {}, overrides = {}, listeners = {} }
PLib.Config = Config

local Schema, Util = PLib.Schema, PLib.Util
local KEY_PATTERN = "^([%a][%w_]*)%.([%a][%w_%.]*)$"

function Config.Split(fullKey)
    return string.match(fullKey or "", KEY_PATTERN)
end

function Config.Define(fullKey, def)
    local ns, key = Config.Split(fullKey)
    assert(ns, "Config.Define: invalid key " .. tostring(fullKey))
    Schema.Validate(def, "config " .. fullKey)
    local ok, normalized = Schema.Check(def, def.default)
    if not ok then error("Config '" .. fullKey .. "': invalid default (" .. normalized .. ")", 2) end
    def.key, def.namespace, def.name, def.default = fullKey, ns, key, normalized
    def.category = def.category or "general"
    if not Config.defs[fullKey] then Config.order[#Config.order + 1] = fullKey end
    Config.defs[fullKey] = def
    return def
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
    return Config.stored[fullKey] == nil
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

function Config.Changed(fullKey, before)
    local after = Config.Get(fullKey)
    if Util.Equal(after, before) then return end
    local emitter = Config.listeners[fullKey]
    if emitter then emitter:Emit("change", after, before) end
    Util.RunHook("PLib.Config.OnChanged", fullKey, after, before)
end

function Config.Snapshot(filter)
    local out = {}
    for key, def in pairs(Config.defs) do
        if filter(def) then
            local value = Config.stored[key]
            if value ~= nil then out[key] = value end
        end
    end
    return out
end

function Config.Apply(values, filter)
    local seen = {}
    for key, value in pairs(values or {}) do
        local def = Config.defs[key]
        if def and filter(def) then
            local ok, normalized = Schema.Check(def, value)
            if ok then
                seen[key] = true
                local before = Config.Get(key)
                Config.stored[key] = normalized
                Config.Changed(key, before)
            end
        end
    end
    for key, def in pairs(Config.defs) do
        if not seen[key] and Config.stored[key] ~= nil and filter(def) then
            local before = Config.Get(key)
            Config.stored[key] = nil
            Config.Changed(key, before)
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
    local ok, value = Schema.Check(def, decodePref(def, def.object:GetString()))
    if ok then return value end
    return def.default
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
