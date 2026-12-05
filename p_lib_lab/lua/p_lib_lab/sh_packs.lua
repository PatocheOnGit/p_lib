local A = PLib.Get("p_lib_lab")
local Bases, Items = PLib.Bases, PLib.Items

A.Config.Define("shopPrices", {
    category = "demo",
    type = "map",
    keys = { type = "string", maxLength = 32, pattern = "^[%w_]+$" },
    of = { type = "int", min = 0, max = 1000000 },
    maxItems = 32,
    default = { apple = 5, medkit = 40, scrap = 2, gem = 120 },
    replicated = true,
})
A.Config.Define("startMoney", { category = "demo", type = "int", default = 250, min = 0, max = 1000000 })

-- Lab wallet: the economy used when no gamemode provides one (DarkRP, Helix... win by priority).
A.wallet = A.wallet or setmetatable({}, { __mode = "k" })

PLib.Capabilities.Provide("economy", "p_lib_lab.wallet", {
    priority = -200,
    Format = function(amount) return PLib.Format.Number(amount, 0) .. " Lab$" end,
    Get = SERVER and function(ply) return A.wallet[ply] or 0 end or nil,
    Add = SERVER and function(ply, amount)
        local balance = (A.wallet[ply] or 0) + amount
        if balance < 0 then return false end
        A.wallet[ply] = balance
        A.Data.Player(ply).Set("money", balance)
        return true
    end or nil,
})

local function heal(amount)
    return function(ply)
        if ply:Health() >= ply:GetMaxHealth() then return false end
        ply:SetHealth(math.min(ply:GetMaxHealth(), ply:Health() + amount))
        return true
    end
end

A.Items.Register("apple", { name = "p_lib_lab.items.apple", icon = "heart", model = "models/props_junk/watermelon01.mdl", stack = 10, weight = 0.5, Use = heal(10) })
A.Items.Register("medkit", { name = "p_lib_lab.items.medkit", icon = "medkit", model = "models/items/healthkit.mdl", stack = 3, weight = 2, Use = heal(50) })
A.Items.Register("scrap", { name = "p_lib_lab.items.scrap", icon = "wrench", model = "models/props_c17/oildrum001.mdl", stack = 50, weight = 0.2 })
A.Items.Register("gem", {
    name = "p_lib_lab.items.gem",
    icon = "star",
    stack = 5,
    weight = 0.1,
    data = { type = "struct", fields = { quality = { type = "int", min = 1, max = 5 } } },
})
A.Items.Register("key", { name = "p_lib_lab.items.key", icon = "lock", stack = 1, weight = 0, noDestroy = true })

A.Loot = PLib.Random.LootTable({
    { item = "scrap", weight = 6, min = 2, max = 6 },
    { item = "apple", weight = 4, min = 1, max = 3 },
    { item = "medkit", weight = 1, min = 1, max = 1 },
    { item = "gem", weight = 1, min = 1, max = 1 },
}, { rolls = 2 })

A.Net.RegisterRequest("shop_buy", {
    privilege = "use",
    rate = { 5, 2 },
    fields = { { "item", "str", 32 }, { "count", "u8" } },
    reply = { { "balance", "i32" } },
})
A.Net.RegisterRequest("shop_balance", { privilege = "use", rate = { 10, 5 }, reply = { { "balance", "i32" }, { "provider", "str", 32 } } })
A.Net.RegisterRequest("screen_press", { privilege = "use", rate = { 5, 3 }, reply = { { "count", "u32" } } })

-- Weapon and entities built on the p_lib bases -------------------------------------

Bases.Weapon("p_lib_lab_scanner", {
    PLibName = "p_lib_lab.bases.scanner",
    Category = "p_lib Lab",
    Spawnable = true,
    AdminOnly = true,
    Slot = 5,
    PLibCooldown = 0.4,
    PLibRange = 2048,
    PLibVars = { { "Int", "Mode" } },
    PLibPrimary = function(self)
        local tr = self:PLibTrace()
        if not tr then return end
        self:PLibFirstTime(function() self:EmitSound("buttons/blip1.wav", 60, self:GetMode() == 0 and 100 or 130) end)
        if CLIENT or not tr.Hit then return end
        local target = IsValid(tr.Entity) and tr.Entity:GetClass() or "world"
        self:PLibNotify("p_lib_lab", self:GetMode() == 0 and "bases.scan" or "bases.scan_distance", {
            target = target,
            distance = math.floor(tr.HitPos:Distance(self:GetOwner():GetShootPos())),
        })
    end,
    PLibSecondary = function(self)
        self:SetMode(1 - self:GetMode())
    end,
})

local CRATE_COOLDOWN = 30

Bases.Entity("p_lib_lab_crate", {
    PLibName = "p_lib_lab.bases.crate",
    Category = "p_lib Lab",
    Spawnable = true,
    AdminOnly = true,
    PLibModel = "models/items/item_item_crate.mdl",
    PLibVars = { { "Int", "Opened" } },
    PLibUse = function(self, ply)
        local inv = Items.Of(ply)
        if not inv then return end
        self.cooldowns = self.cooldowns or {}
        local sid = ply:SteamID64() or tostring(ply:UserID())
        if (self.cooldowns[sid] or 0) > CurTime() then
            return A.Notify(ply, "bases.crate_wait", { seconds = math.ceil(self.cooldowns[sid] - CurTime()) }, PLib.NOTIFY_ERROR)
        end
        self.cooldowns[sid] = CurTime() + CRATE_COOLDOWN
        local got = {}
        for _, drop in ipairs(A.Loot:Roll(PLib.Random.New(os.time() + ply:UserID()))) do
            local id = A.Items.Id(drop.item)
            local data = drop.item == "gem" and { quality = math.random(1, 5) } or nil
            local added = inv:Add(id, drop.count, data)
            if added > 0 then got[#got + 1] = added .. " " .. Items.Name(id, { n = added }) end
        end
        self:SetOpened(self:GetOpened() + 1)
        A.Notify(ply, #got > 0 and "bases.crate_loot" or "bases.crate_full", { loot = table.concat(got, ", ") })
    end,
    PLibDrawInfo = function(self)
        local pos = self:GetPos() + Vector(0, 0, self:OBBMaxs().z + 12)
        if pos:DistToSqr(EyePos()) > self.PLibDrawDistance ^ 2 then return end
        local UI = PLib.UI
        cam.Start3D2D(pos, Angle(0, EyeAngles().y - 90, 90), 0.1)
        UI.Draw.Text(A.L("bases.crate_label", { n = self:GetOpened() }), UI.Fonts.Get(48, "semibold"), 0, 0, UI.Theme.Color("text"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        cam.End3D2D()
    end,
})

Bases.Entity("p_lib_lab_screen", {
    PLibName = "p_lib_lab.bases.screen",
    Category = "p_lib Lab",
    Spawnable = true,
    AdminOnly = true,
    PLibModel = "models/props_lab/monitor01a.mdl",
    PLibScreen = function()
        return {
            app = "p_lib_lab.screen",
            w = 512, h = 320, scale = 0.1,
            pos = Vector(4, -25.6, 76), ang = Angle(0, 90, 90),
            namespaces = { "p_lib_lab" },
            handlers = A.ScreenHandlers,
            onReady = A.ScreenReady,
        }
    end,
})
