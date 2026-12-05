local Entities = { meta = setmetatable({}, { __mode = "k" }), counts = {} }
PLib.Entities = Entities

function Entities.Set(ent, key, value)
    local data = Entities.meta[ent]
    if not data then
        data = {}
        Entities.meta[ent] = data
    end
    data[key] = value
end

function Entities.Get(ent, key)
    local data = Entities.meta[ent]
    return data and data[key]
end

local function countKey(owner, tag)
    local sid = (IsValid(owner) and owner:IsPlayer()) and (owner:SteamID64() or owner:UserID()) or "world"
    return tostring(sid) .. "|" .. tostring(tag or "")
end

function Entities.Count(owner, tag)
    return Entities.counts[countKey(owner, tag)] or 0
end

function Entities.Owner(ent)
    if not IsValid(ent) then return nil end
    if ent.CPPIGetOwner then
        local owner = ent:CPPIGetOwner()
        if IsValid(owner) then return owner end
    end
    return Entities.Get(ent, "p_lib.owner")
end

if SERVER then
    function Entities.Lifetime(ent, seconds)
        timer.Simple(seconds, function()
            if IsValid(ent) then ent:Remove() end
        end)
    end

    function Entities.Spawn(class, opts)
        opts = opts or {}
        local owner, tag = opts.owner, opts.tag
        if opts.limit and Entities.Count(owner, tag) >= opts.limit then return nil, "limit" end
        local ent = ents.Create(class)
        if not IsValid(ent) then return nil, "create" end
        if opts.model then ent:SetModel(opts.model) end
        ent:SetPos(opts.pos or Vector(0, 0, 0))
        if opts.ang then ent:SetAngles(opts.ang) end
        ent:Spawn()
        ent:Activate()
        if opts.freeze then
            local phys = ent:GetPhysicsObject()
            if IsValid(phys) then phys:EnableMotion(false) end
        end
        if IsValid(owner) then
            Entities.Set(ent, "p_lib.owner", owner)
            if ent.CPPISetOwner then ent:CPPISetOwner(owner) end
        end
        local key = countKey(owner, tag)
        Entities.counts[key] = (Entities.counts[key] or 0) + 1
        Entities.Set(ent, "p_lib.tag", tag)
        ent:CallOnRemove("PLib.Entities", function()
            Entities.counts[key] = math.max(0, (Entities.counts[key] or 1) - 1)
        end)
        if opts.lifetime then Entities.Lifetime(ent, opts.lifetime) end
        if opts.undo ~= false and IsValid(owner) and owner:IsPlayer() and undo then
            undo.Create(opts.undoName or "PLib")
            undo.AddEntity(ent)
            undo.SetPlayer(owner)
            undo.Finish()
        end
        return ent
    end

    function Entities.RemoveTagged(tag, owner)
        local n = 0
        for ent, data in pairs(Entities.meta) do
            if IsValid(ent) and data["p_lib.tag"] == tag and (owner == nil or data["p_lib.owner"] == owner) then
                ent:Remove()
                n = n + 1
            end
        end
        return n
    end
end
