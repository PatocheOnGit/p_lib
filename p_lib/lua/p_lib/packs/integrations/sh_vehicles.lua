local Integrations = PLib.Integrations
local Call = Integrations.Call

local function seatPlayers(seats, out, skip)
    for _, seat in pairs(seats or {}) do
        if IsValid(seat) then
            local ply = seat:GetDriver()
            if IsValid(ply) and ply ~= skip then out[#out + 1] = ply end
        end
    end
    return out
end

local function isSimfphys(ent)
    return IsValid(ent) and isfunction(ent.IsSimfphyscar) and ent:IsSimfphyscar() == true
end

Integrations.Add("simfphys", {
    priority = 60,
    detect = function()
        return istable(simfphys)
    end,
    provides = {
        vehicle = {
            Handles = isSimfphys,
            Name = function(ent)
                local known = list.Get("simfphys_vehicles")[Call(ent, "GetSpawn_List") or ""]
                return known and known.Name or ent.PrintName
            end,
            Health = function(ent) return ent:GetCurHealth(), ent:GetMaxHealth() end,
            Fuel = function(ent) return ent:GetFuel(), ent:GetMaxFuel() end,
            SetFuel = SERVER and function(ent, amount) ent:SetFuel(amount) end or nil,
            Repair = SERVER and function(ent)
                ent:SetCurHealth(ent:GetMaxHealth())
                Call(ent, "SetOnFire", false)
                Call(ent, "SetOnSmoke", false)
                if istable(ent.Wheels) then
                    for _, wheel in pairs(ent.Wheels) do
                        if IsValid(wheel) then Call(wheel, "SetDamaged", false) end
                    end
                end
                Call(ent, "OnRepaired")
                hook.Run("simfphysOnRepaired", ent)
            end or nil,
            Passengers = function(ent)
                return seatPlayers(Call(ent, "GetPassengerSeats"), {}, Call(ent, "GetDriver"))
            end,
        },
    },
})

local function isLVS(ent)
    return IsValid(ent) and ent.LVS == true and isfunction(ent.GetHP)
end

local function fuelTank(ent)
    local tank = Call(ent, "GetFuelTank")
    if IsValid(tank) then return tank end
end

local function restore(part)
    if isfunction(part.GetMaxHP) and isfunction(part.SetHP) then part:SetHP(part:GetMaxHP()) end
    if isfunction(part.GetDestroyed) and part:GetDestroyed() then Call(part, "SetDestroyed", false) end
    Call(part, "OnRepaired")
end

Integrations.Add("lvs", {
    priority = 60,
    detect = function()
        return istable(LVS)
    end,
    provides = {
        vehicle = {
            Handles = isLVS,
            Name = function(ent) return ent.PrintName end,
            Health = function(ent) return ent:GetHP(), ent:GetMaxHP() end,
            Fuel = function(ent)
                local tank = fuelTank(ent)
                if tank then return math.floor((tank:GetFuel() or 0) * 100 + 0.5), 100 end
            end,
            SetFuel = SERVER and function(ent, amount)
                local tank = fuelTank(ent)
                if tank then tank:SetFuel(math.Clamp(amount / 100, 0, 1)) end
            end or nil,
            Repair = SERVER and function(ent)
                restore(ent)
                for _, child in ipairs(ent:GetChildren()) do
                    if IsValid(child) and isfunction(child.GetMaxHP) then restore(child) end
                end
            end or nil,
            Passengers = function(ent)
                local everyone = Call(ent, "GetEveryone") or {}
                local driver = Call(ent, "GetDriver")
                local out = {}
                for _, ply in ipairs(everyone) do
                    if IsValid(ply) and ply ~= driver then out[#out + 1] = ply end
                end
                return out
            end,
        },
    },
})

local function isSVMod(ent)
    return IsValid(ent) and istable(SVMOD) and isfunction(SVMOD.IsVehicle) and SVMOD:IsVehicle(ent) == true
end

Integrations.Add("svmod", {
    priority = 50,
    detect = function()
        return istable(SVMOD)
    end,
    provides = {
        vehicle = {
            Handles = isSVMod,
            Health = function(ent) return Call(ent, "SV_GetHealth"), Call(ent, "SV_GetMaxHealth") end,
            Fuel = function(ent) return Call(ent, "SV_GetFuel"), Call(ent, "SV_GetMaxFuel") end,
            SetFuel = SERVER and function(ent, amount) Call(ent, "SV_SetFuel", amount) end or nil,
            Repair = SERVER and function(ent) Call(ent, "SV_FullRepair") end or nil,
            Passengers = function(ent)
                local driver = Call(ent, "GetDriver")
                local out = {}
                for _, ply in ipairs(Call(ent, "SV_GetAllPlayers") or {}) do
                    if IsValid(ply) and ply ~= driver then out[#out + 1] = ply end
                end
                return out
            end,
        },
    },
})

local function isVCMod(ent)
    return IsValid(ent) and isfunction(ent.VC_getHealth) and isfunction(ent.VC_fuelGet)
end

Integrations.Add("vcmod", {
    priority = 40,
    detect = function()
        return true
    end,
    provides = {
        vehicle = {
            Handles = isVCMod,
            Name = function(ent) return Call(ent, "VC_getName", nil) end,
            Health = function(ent)
                local max = Call(ent, "VC_getHealthMax")
                local value = Call(ent, "VC_getHealth", false)
                if not max or max <= 0 or not value or value < 0 then return nil end
                return value, max
            end,
            Fuel = function(ent)
                local max = Call(ent, "VC_fuelGetMax")
                local value = Call(ent, "VC_fuelGet", false)
                if not max or max <= 0 or not value or value < 0 then return nil end
                return value, max
            end,
            SetFuel = SERVER and function(ent, amount) Call(ent, "VC_fuelSet", amount) end or nil,
            Repair = SERVER and function(ent)
                if isfunction(ent.VC_repairFull_Admin) then
                    ent:VC_repairFull_Admin()
                    return
                end
                local max = Call(ent, "VC_getHealthMax")
                if max then Call(ent, "VC_setHealth", max) end
            end or nil,
        },
    },
})
