local Config, Net = PLib.Config, PLib.Net

function Config.RequestAll()
    Net.SendToServer("p_lib.config.open")
end

function Config.Set(key, value)
    if not Config.defs[key] then return false end
    Net.SendToServer("p_lib.config.set", { key = key, value = util.TableToJSON({ v = value }) })
    return true
end

function Config.Reset(key)
    if not Config.defs[key] then return false end
    Net.SendToServer("p_lib.config.reset", { key = key })
    return true
end

function Config.CanEdit(key)
    local def = Config.defs[key]
    return def ~= nil and PLib.Perm.Has(LocalPlayer(), def.namespace .. ".config")
end
