local State = { defs = {}, values = setmetatable({}, { __mode = "k" }), dirty = {}, nearby = {}, seen = setmetatable({}, { __mode = "k" }) }
PLib.State = State

local Schema, Net, Util, Perm = PLib.Schema, PLib.Net, PLib.Util, PLib.Perm
local VISIBILITY = { self = true, all = true, privilege = true, none = true, nearby = true }
local NEARBY_SCAN = "PLib.State.Nearby"
local FLUSH = "PLib.State.Flush"

Net.Register("p_lib.state", { dir = "toClient", fields = { { "data", "json" }, { "full", "bool" } } })

function State.Define(fullKey, def)
    assert(type(fullKey) == "string" and PLib.Config.Split(fullKey), "State.Define: key must be namespace.name")
    assert(VISIBILITY[def.visibility or "self"], "State.Define: visibility must be self, all, privilege, nearby or none")
    Schema.Validate(def, "state " .. fullKey)
    assert(def.type ~= "vector", "State.Define: vector states are not supported (send x, y, z as numbers)")
    def.visibility = def.visibility or "self"
    if def.visibility == "privilege" then assert(type(def.privilege) == "string", "State.Define: privilege visibility needs a privilege name") end
    if def.default ~= nil then
        local ok, normalized = Schema.Check(def, def.default)
        assert(ok, "State.Define: invalid default for " .. fullKey)
        def.default = normalized
    end
    if def.visibility == "nearby" then
        def.radius = def.radius or 1000
        assert(type(def.radius) == "number" and def.radius > 0, "State.Define: nearby visibility needs a positive radius")
        State.nearby[fullKey] = def
        if SERVER and not timer.Exists(NEARBY_SCAN) then timer.Create(NEARBY_SCAN, 0.5, 0, function() State.ScanNearby() end) end
    end
    def.key = fullKey
    State.defs[fullKey] = def
    return def
end

function State.Get(ply, key)
    local values = State.values[ply]
    local value = values and values[key]
    if value ~= nil then return value end
    local def = State.defs[key]
    return def and def.default
end

function State.CanSee(viewer, owner, key)
    local def = State.defs[key]
    if not def then return false end
    local mode = def.visibility
    if mode == "all" then return true end
    if mode == "none" then return false end
    if mode == "privilege" then return Perm.Has(viewer, def.privilege) end
    if viewer == owner then return true end
    if mode == "nearby" then
        return IsValid(viewer) and IsValid(owner) and viewer:GetPos():DistToSqr(owner:GetPos()) <= def.radius * def.radius
    end
    return false
end

if SERVER then
    local function readyPlayers()
        return PLib.Sync.ReadyPlayers()
    end

    function State.Recipients(owner, key)
        local out = {}
        for _, viewer in ipairs(readyPlayers()) do
            if State.CanSee(viewer, owner, key) then out[#out + 1] = viewer end
        end
        return out
    end

    function State.Set(ply, key, value)
        local def = State.defs[key]
        assert(def, "State.Set: unknown key " .. tostring(key))
        if not IsValid(ply) then return false end
        if value == nil then value = def.default end
        local normalized
        if value ~= nil then
            local ok, clean = Schema.Check(def, value)
            if not ok then return false, clean end
            normalized = clean
        end
        local values = State.values[ply]
        if not values then
            values = {}
            State.values[ply] = values
        end
        if Util.Equal(values[key], normalized) then return true end
        local before = values[key]
        values[key] = normalized
        if def.visibility ~= "none" then
            State.dirty[ply] = State.dirty[ply] or {}
            State.dirty[ply][key] = true
            if not timer.Exists(FLUSH) then timer.Create(FLUSH, 0.05, 1, State.Flush) end
        end
        Util.RunHook("PLib.State.OnChanged", ply, key, normalized, before)
        return true
    end

    local function markSeen(viewer, owner, key, seen)
        if viewer == owner or not State.nearby[key] then return end
        local byOwner = State.seen[viewer]
        if not byOwner then
            byOwner = setmetatable({}, { __mode = "k" })
            State.seen[viewer] = byOwner
        end
        byOwner[owner] = byOwner[owner] or {}
        byOwner[owner][key] = seen or nil
    end

    -- Nearby states follow players around: sent when a viewer comes in range, erased when it leaves.
    function State.ScanNearby()
        if next(State.nearby) == nil then return end
        local batches = {}
        local viewers = readyPlayers()
        for owner, values in pairs(State.values) do
            if IsValid(owner) then
                local index = tostring(owner:EntIndex())
                for key in pairs(State.nearby) do
                    if values[key] ~= nil then
                        for _, viewer in ipairs(viewers) do
                            if viewer ~= owner then
                                local can = State.CanSee(viewer, owner, key)
                                local byOwner = State.seen[viewer]
                                local seen = byOwner and byOwner[owner] and byOwner[owner][key]
                                if can ~= (seen == true) then
                                    local batch = batches[viewer] or {}
                                    batches[viewer] = batch
                                    batch[index] = batch[index] or {}
                                    if can then
                                        batch[index][key] = values[key]
                                    else
                                        batch[index]["$clear"] = batch[index]["$clear"] or {}
                                        table.insert(batch[index]["$clear"], key)
                                    end
                                    markSeen(viewer, owner, key, can)
                                end
                            end
                        end
                    end
                end
            end
        end
        for viewer, batch in pairs(batches) do
            if IsValid(viewer) then Net.Send("p_lib.state", { data = batch, full = false }, viewer) end
        end
    end

    function State.Flush()
        local batches = {}
        for owner, keys in pairs(State.dirty) do
            if IsValid(owner) then
                local index = tostring(owner:EntIndex())
                for key in pairs(keys) do
                    local value = State.Get(owner, key)
                    for _, viewer in ipairs(State.Recipients(owner, key)) do
                        markSeen(viewer, owner, key, true)
                        local batch = batches[viewer]
                        if not batch then
                            batch = {}
                            batches[viewer] = batch
                        end
                        batch[index] = batch[index] or {}
                        batch[index][key] = value
                    end
                end
            end
        end
        State.dirty = {}
        for viewer, batch in pairs(batches) do
            if IsValid(viewer) then Net.Send("p_lib.state", { data = batch, full = false }, viewer) end
        end
    end

    function State.SendSnapshot(viewer)
        local batch = {}
        for owner, values in pairs(State.values) do
            if IsValid(owner) then
                local index = tostring(owner:EntIndex())
                for key, value in pairs(values) do
                    if State.CanSee(viewer, owner, key) then
                        markSeen(viewer, owner, key, true)
                        batch[index] = batch[index] or {}
                        batch[index][key] = value
                    end
                end
            end
        end
        Net.Send("p_lib.state", { data = batch, full = true }, viewer)
    end

    hook.Add("PLib.PlayerReady", "PLib.State", State.SendSnapshot)
    hook.Add("PLib.Perm.OnChanged", "PLib.State", function(ply)
        if IsValid(ply) and PLib.Sync.IsReady(ply) then State.SendSnapshot(ply) end
    end)
    hook.Add("PlayerDisconnected", "PLib.State", function(ply)
        State.values[ply] = nil
        State.dirty[ply] = nil
        State.seen[ply] = nil
        for _, byOwner in pairs(State.seen) do byOwner[ply] = nil end
    end)
else
    Net.Receive("p_lib.state", function(data)
        if data.full then State.values = setmetatable({}, { __mode = "k" }) end
        for index, entries in pairs(data.data) do
            local owner = Entity(tonumber(index) or 0)
            if IsValid(owner) and type(entries) == "table" then
                local values = State.values[owner]
                if not values then
                    values = {}
                    State.values[owner] = values
                end
                if type(entries["$clear"]) == "table" then
                    for _, key in ipairs(entries["$clear"]) do
                        if State.defs[key] and values[key] ~= nil then
                            local before = values[key]
                            values[key] = nil
                            Util.RunHook("PLib.State.OnChanged", owner, key, nil, before)
                        end
                    end
                    entries["$clear"] = nil
                end
                for key, value in pairs(entries) do
                    local def = State.defs[key]
                    if def then
                        local ok, clean = Schema.Check(def, value)
                        if ok then
                            local before = values[key]
                            values[key] = clean
                            Util.RunHook("PLib.State.OnChanged", owner, key, clean, before)
                        end
                    end
                end
            end
        end
    end)
end
