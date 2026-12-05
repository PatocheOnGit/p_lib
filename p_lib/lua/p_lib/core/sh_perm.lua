local Perm = { privileges = {}, order = {}, granted = {} }
PLib.Perm = Perm

local ACCESS = { user = 0, admin = 1, superadmin = 2, nobody = 3 }
local CACHE_TTL = 30
local NAME_PATTERN = "^[%a][%w_]*%.[%w_%.]+$"

Perm.ACCESS = ACCESS

PLib.Console = PLib.Console or setmetatable({}, { __tostring = function() return "Console" end })

local cache = setmetatable({}, { __mode = "k" })

local function camiReady()
    return CAMI ~= nil and CAMI.RegisterPrivilege ~= nil and CAMI.PlayerHasAccess ~= nil
end

local function registerWithCAMI(priv)
    if camiReady() then CAMI.RegisterPrivilege({ Name = priv.Name, MinAccess = priv.MinAccess, Description = priv.Description }) end
end

function Perm.Register(name, minAccess, description)
    assert(type(name) == "string" and string.find(name, NAME_PATTERN), "Perm.Register: invalid privilege name " .. tostring(name))
    assert(minAccess == "user" or minAccess == "admin" or minAccess == "superadmin", "Perm.Register: MinAccess must be user, admin or superadmin")
    local priv = { Name = name, MinAccess = minAccess, Description = description or "" }
    if not Perm.privileges[name] then Perm.order[#Perm.order + 1] = name end
    Perm.privileges[name] = priv
    registerWithCAMI(priv)
    return priv
end

function Perm.UsesCAMI()
    return camiReady()
end

hook.Add("InitPostEntity", "PLib.Perm.CAMI", function()
    if not camiReady() or not CAMI.GetPrivilege then return end
    for _, priv in pairs(Perm.privileges) do
        if not CAMI.GetPrivilege(priv.Name) then registerWithCAMI(priv) end
    end
end)

local function rank(ply)
    if ply:IsSuperAdmin() then return ACCESS.superadmin end
    if ply:IsAdmin() then return ACCESS.admin end
    return ACCESS.user
end

local function requiredLevel(name)
    local priv = Perm.privileges[name]
    local level = priv and ACCESS[priv.MinAccess] or ACCESS.superadmin
    local Config = PLib.Config
    local overrides = Config and Config.Get("p_lib.permissionOverrides")
    local override = overrides and overrides[name]
    if override then level = ACCESS[override] or level end
    return level
end

function Perm.Fallback(ply, name)
    return rank(ply) >= requiredLevel(name)
end

if SERVER then
    local function query(ply, name)
        if game.SinglePlayer() then return true end
        if not camiReady() then return Perm.Fallback(ply, name) end
        local priv = Perm.privileges[name]
        local answered, result = false, false
        CAMI.PlayerHasAccess(ply, name, function(has)
            answered, result = true, has == true
            if IsValid(ply) then
                cache[ply] = cache[ply] or {}
                cache[ply][name] = { value = result, at = SysTime() }
            end
        end, nil, { Fallback = priv and priv.MinAccess or "superadmin" })
        if answered then return result end
        return priv ~= nil and priv.MinAccess == "user"
    end

    function Perm.Has(ply, name)
        if ply == PLib.Console then return true end
        if not IsValid(ply) or not ply:IsPlayer() then return false end
        local entries = cache[ply]
        local entry = entries and entries[name]
        if entry and SysTime() - entry.at < CACHE_TTL then return entry.value end
        return query(ply, name)
    end

    function Perm.Invalidate(ply)
        if ply then cache[ply] = nil else cache = setmetatable({}, { __mode = "k" }) end
    end

    function Perm.GrantedFor(ply)
        local list = {}
        for _, name in ipairs(Perm.order) do
            if Perm.Has(ply, name) then list[#list + 1] = name end
        end
        return list
    end

    function Perm.PlayersWith(name)
        local list = {}
        for _, ply in player.Iterator() do
            if Perm.Has(ply, name) then list[#list + 1] = ply end
        end
        return list
    end
else
    function Perm.SetGranted(list)
        local set = {}
        for _, name in ipairs(list) do set[name] = true end
        Perm.granted = set
        PLib.Util.RunHook("PLib.Perm.OnChanged")
    end

    function Perm.Has(ply, name)
        ply = ply or LocalPlayer()
        if ply ~= LocalPlayer() then return false end
        if game.SinglePlayer() then return true end
        return Perm.granted[name] == true
    end
end

function Perm.CanTarget(actor, target)
    if actor == PLib.Console or actor == target then return true end
    if not IsValid(actor) or not IsValid(target) then return false end
    if camiReady() and CAMI.UsergroupInherits then
        local a, t = actor:GetUserGroup(), target:GetUserGroup()
        if a == t then return true end
        if CAMI.UsergroupInherits(t, a) and not CAMI.UsergroupInherits(a, t) then return false end
        if CAMI.UsergroupInherits(a, t) then return true end
    end
    return rank(actor) >= rank(target)
end
