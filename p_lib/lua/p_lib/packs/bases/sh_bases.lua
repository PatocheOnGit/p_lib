local Bases = PLib.Bases or { weapons = {}, entities = {} }
PLib.Bases = Bases

local CLASS_PATTERN = "^[%l][%l%d_]*$"
local ACTION_SLOT = 31

local function setupVars(self, vars)
    local counters = {}
    for _, var in ipairs(vars or {}) do
        local kind, name = var[1], var[2]
        local slot = counters[kind] or 0
        assert(slot < ACTION_SLOT, "p_lib bases: too many " .. kind .. " variables")
        counters[kind] = slot + 1
        self:NetworkVar(kind, slot, name)
    end
end

local function phrase(spec)
    local ns, key = string.match(tostring(spec or ""), "^([%w_]+)%.(.+)$")
    if not ns then return nil end
    return PLib.I18n.T(ns, key)
end

local function owner(ent)
    local provider = PLib.Capabilities.For and PLib.Capabilities.For("owner", ent, "Get")
    if provider then
        local ok, who = pcall(provider.Get, ent)
        if ok and IsValid(who) then return who end
    end
    if PLib.Entities then return PLib.Entities.Owner(ent) end
    if isfunction(ent.CPPIGetOwner) then
        local who = ent:CPPIGetOwner()
        if IsValid(who) then return who end
    end
end

-- Weapon base -----------------------------------------------------------------

local SWEP = {
    Base = "weapon_base",
    PrintName = "p_lib weapon",
    Author = "p_lib",
    Spawnable = false,
    UseHands = true,
    ViewModel = "models/weapons/c_pistol.mdl",
    WorldModel = "models/weapons/w_pistol.mdl",
    ViewModelFOV = 54,
    DrawAmmo = false,
    Primary = { ClipSize = -1, DefaultClip = -1, Automatic = false, Ammo = "none" },
    Secondary = { ClipSize = -1, DefaultClip = -1, Automatic = false, Ammo = "none" },
    PLibRange = 4096,
}

function SWEP:SetupDataTables()
    setupVars(self, self.PLibVars)
    self:NetworkVar("Float", ACTION_SLOT, "PLibNextAction")
    if self.PLibSetupDataTables then self:PLibSetupDataTables() end
end

-- Predicted cooldown: networked, so the client predicts it and the server stays the judge.
function SWEP:PLibAction(seconds)
    if CurTime() < self:GetPLibNextAction() then return false end
    self:SetPLibNextAction(CurTime() + (seconds or 0.5))
    return true
end

function SWEP:PLibTrace(range, mask)
    local ply = self:GetOwner()
    if not IsValid(ply) then return nil end
    if SERVER and ply:IsPlayer() then ply:LagCompensation(true) end
    local start = ply:GetShootPos()
    local tr = util.TraceLine({
        start = start,
        endpos = start + ply:GetAimVector() * (range or self.PLibRange),
        filter = ply,
        mask = mask or MASK_SHOT,
    })
    if SERVER and ply:IsPlayer() then ply:LagCompensation(false) end
    return tr
end

function SWEP:PLibFirstTime(fn, ...)
    if game.SinglePlayer() or IsFirstTimePredicted() then return fn(self, ...) end
end

function SWEP:PLibNotify(ns, key, args, kind)
    if SERVER and IsValid(self:GetOwner()) then PLib.Notify(self:GetOwner(), ns, key, args, kind) end
end

function SWEP:PrimaryAttack()
    if self.PLibPrimary and self:PLibAction(self.PLibCooldown or 0.5) then self:PLibPrimary() end
end

function SWEP:SecondaryAttack()
    if self.PLibSecondary and self:PLibAction(self.PLibCooldown or 0.5) then self:PLibSecondary() end
end

Bases.WeaponBase = SWEP

-- Entity base -----------------------------------------------------------------

local ENT = {
    Type = "anim",
    Base = "base_anim",
    PrintName = "p_lib entity",
    Author = "p_lib",
    Spawnable = false,
    PLibModel = "models/props_junk/wood_crate001a.mdl",
    PLibUseDistance = 120,
    PLibUseCooldown = 0.5,
    PLibDrawDistance = 400,
}

function ENT:SetupDataTables()
    setupVars(self, self.PLibVars)
    if self.PLibSetupDataTables then self:PLibSetupDataTables() end
end

function ENT:Initialize()
    if SERVER then
        self:SetModel(self.PLibModel)
        self:PhysicsInit(SOLID_VPHYSICS)
        self:SetMoveType(MOVETYPE_VPHYSICS)
        self:SetSolid(SOLID_VPHYSICS)
        self:SetUseType(SIMPLE_USE)
        local phys = self:GetPhysicsObject()
        if IsValid(phys) then phys:Wake() end
    end
    if CLIENT and self.PLibScreen and PLib.Screens then
        local spec = isfunction(self.PLibScreen) and self:PLibScreen() or PLib.Util.Copy(self.PLibScreen)
        PLib.Screens.Attach(self, spec)
    end
    if self.PLibInit then self:PLibInit() end
end

function ENT:PLibOwner()
    return owner(self)
end

if SERVER then
    function ENT:Use(activator)
        if not IsValid(activator) or not activator:IsPlayer() or not self.PLibUse then return end
        if activator:GetPos():DistToSqr(self:GetPos()) > self.PLibUseDistance ^ 2 then return end
        self.plibUses = self.plibUses or setmetatable({}, { __mode = "k" })
        local now = CurTime()
        if (self.plibUses[activator] or 0) > now then return end
        self.plibUses[activator] = now + self.PLibUseCooldown
        self:PLibUse(activator)
    end
end

if CLIENT then
    function ENT:Draw(flags)
        self:DrawModel(flags)
        if self.PLibDrawInfo then self:PLibDrawInfo() end
    end

    -- on a full update OnRemove runs but the entity comes back without Initialize, keep its screen
    function ENT:OnRemove(fullUpdate)
        if not fullUpdate and PLib.Screens then PLib.Screens.Detach(self) end
        if self.PLibRemove then self:PLibRemove(fullUpdate) end
    end
else
    function ENT:OnRemove()
        if self.PLibRemove then self:PLibRemove() end
    end
end

Bases.EntityBase = ENT

-- Registration -----------------------------------------------------------------

local function localize(class, def, kind)
    if not def.PLibName then return end
    local name = phrase(def.PLibName)
    if not name or name == def.PLibName then return end
    def.PrintName = name
    if CLIENT then language.Add(class, name) end
    local registered = kind == "weapon" and weapons.GetStored(class) or scripted_ents.GetStored(class)
    if registered then
        local tbl = registered.t or registered
        tbl.PrintName = name
    end
end

function Bases.Weapon(class, def)
    assert(type(class) == "string" and string.find(class, CLASS_PATTERN), "Bases.Weapon: invalid class")
    def.Base = def.Base or "p_lib_weapon"
    localize(class, def, "weapon")
    weapons.Register(def, class)
    Bases.weapons[class] = def
    return def
end

function Bases.Entity(class, def)
    assert(type(class) == "string" and string.find(class, CLASS_PATTERN), "Bases.Entity: invalid class")
    def.Type = def.Type or "anim"
    def.Base = def.Base or "p_lib_entity"
    localize(class, def, "entity")
    scripted_ents.Register(def, class)
    Bases.entities[class] = def
    return def
end

function Bases.Relocalize()
    for class, def in pairs(Bases.weapons) do localize(class, def, "weapon") end
    for class, def in pairs(Bases.entities) do localize(class, def, "entity") end
end

weapons.Register(SWEP, "p_lib_weapon")
scripted_ents.Register(ENT, "p_lib_entity")

if CLIENT then
    cvars.AddChangeCallback("p_lib_language", function() timer.Simple(0, Bases.Relocalize) end, "PLib.Bases")
end
