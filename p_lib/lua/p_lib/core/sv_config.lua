local Config, Net, Storage, Schema, Sync, Util = PLib.Config, PLib.Net, PLib.Storage, PLib.Schema, PLib.Sync, PLib.Util

local TABLE = "p_lib_config"

Storage.Define(TABLE, {
    columns = {
        { "key", "text", primary = true, size = 128 },
        { "value", "text", notNull = true, long = true },
    },
})

local function encode(value)
    return util.TableToJSON({ v = value })
end

function Config.ParseValue(text)
    if type(text) ~= "string" or #text > 8192 then return nil end
    local data = util.JSONToTable(text)
    if type(data) ~= "table" then return nil end
    return data.v
end

function Config.Load(callback)
    Storage.Select(TABLE, {}, function(rows)
        for _, row in ipairs(rows or {}) do
            local def = Config.defs[row.key]
            local value = Config.ParseValue(row.value)
            if def and value ~= nil then
                local ok, normalized = Schema.Check(def, value)
                if ok then
                    local before = Config.Get(row.key)
                    Config.stored[row.key] = normalized
                    Config.Changed(row.key, before)
                else
                    PLib.Log.Warn("ignoring invalid stored value for %s: %s", row.key, normalized)
                end
            end
        end
        Config.loaded = true
        Util.RunHook("PLib.Config.OnLoaded")
        if callback then callback() end
    end)
end

function Config.CanEdit(actor, key)
    local def = Config.defs[key]
    if not def then return false end
    return PLib.Perm.Has(actor, def.namespace .. ".config")
end

function Config.Set(key, value, actor)
    local def = Config.defs[key]
    if not def then return false, "config.unknown_key" end
    local ok, normalized = Schema.Check(def, value)
    if not ok then return false, "config.invalid_value", normalized end
    local before = Config.Get(key)
    Config.stored[key] = normalized
    Storage.Upsert(TABLE, { key = key, value = encode(normalized) }, { "key" })
    local sid, name = Util.Identity(actor or PLib.Console)
    PLib.Log.Info("%s (%s) set %s = %s", name, sid, key, Config.Display(key, normalized))
    Config.Changed(key, before)
    Sync.BroadcastConfig(key)
    return true
end

function Config.Reset(key, actor)
    if not Config.defs[key] then return false, "config.unknown_key" end
    local before = Config.Get(key)
    Config.stored[key] = nil
    Storage.Delete(TABLE, { key = key })
    local sid, name = Util.Identity(actor or PLib.Console)
    PLib.Log.Info("%s (%s) reset %s", name, sid, key)
    Config.Changed(key, before)
    Sync.BroadcastConfig(key)
    return true
end

Net.Receive("p_lib.config.open", function(ply)
    if next(Sync.EditableNamespaces(ply)) == nil then return end
    Sync.editors[ply] = true
    Sync.SendConfig(ply, true)
end)

Net.Receive("p_lib.config.set", function(ply, data)
    if not Config.CanEdit(ply, data.key) then return end
    local value = Config.ParseValue(data.value)
    if value == nil then return PLib.Notify(ply, "p_lib", "config.invalid_value", { key = data.key }, PLib.NOTIFY_ERROR) end
    local ok, reason = Config.Set(data.key, value, ply)
    if not ok then return PLib.Notify(ply, "p_lib", reason, { key = data.key }, PLib.NOTIFY_ERROR) end
    PLib.Notify(ply, "p_lib", "config.saved", { key = data.key }, PLib.NOTIFY_SUCCESS)
end)

Net.Receive("p_lib.config.reset", function(ply, data)
    if not Config.CanEdit(ply, data.key) then return end
    local ok, reason = Config.Reset(data.key, ply)
    if not ok then return PLib.Notify(ply, "p_lib", reason, { key = data.key }, PLib.NOTIFY_ERROR) end
    PLib.Notify(ply, "p_lib", "config.reset_done", { key = data.key }, PLib.NOTIFY_SUCCESS)
end)
