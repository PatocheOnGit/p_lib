local Integrations = PLib.Integrations
local Call = Integrations.Call

local function darkrpPlayer(ply)
    return IsValid(ply) and ply:IsPlayer() and ply.getDarkRPVar ~= nil
end

local function anyOr(check)
    return function(ply) return ply == nil or check(ply) end
end

Integrations.Add("darkrp", {
    priority = 100,
    detect = function() return istable(DarkRP) and isfunction(DarkRP.formatMoney) end,
    provides = {
        economy = {
            Handles = anyOr(darkrpPlayer),
            Get = function(ply) return tonumber(ply:getDarkRPVar("money")) or 0 end,
            Format = function(amount) return DarkRP.formatMoney(amount) end,
            CanAfford = function(ply, amount) return Call(ply, "canAfford", amount) == true end,
            Add = SERVER and function(ply, amount)
                if not isfunction(ply.addMoney) then return false end
                ply:addMoney(amount)
                return true
            end or nil,
        },
        job = {
            Handles = anyOr(darkrpPlayer),
            Name = function(ply) return ply:getDarkRPVar("job") or team.GetName(ply:Team()) end,
            IsPolice = function(ply) return Call(ply, "isCP") == true end,
            IsMedic = function(ply) return Call(ply, "isMedic") == true end,
            Set = SERVER and function(ply, teamId)
                if not isfunction(ply.changeTeam) then return false end
                return ply:changeTeam(teamId, true, true) ~= false
            end or nil,
        },
        police = {
            Handles = anyOr(darkrpPlayer),
            IsArrested = function(ply) return Call(ply, "isArrested") == true end,
            IsWanted = function(ply) return Call(ply, "isWanted") == true end,
            WantedReason = function(ply) return Call(ply, "getWantedReason") end,
            Arrest = SERVER and function(ply, actor, seconds) return Call(ply, "arrest", seconds, actor) ~= false end or nil,
            UnArrest = SERVER and function(ply, actor) return Call(ply, "unArrest", actor) ~= false end or nil,
            Wanted = SERVER and function(ply, actor, reason) return Call(ply, "wanted", actor, reason) ~= false end or nil,
            UnWanted = SERVER and function(ply, actor) return Call(ply, "unWanted", actor) ~= false end or nil,
        },
        owner = {
            priority = 100,
            Handles = function(ent) return ent == nil or isfunction(ent.getDoorOwner) end,
            Get = function(ent)
                local owner = Call(ent, "getDoorOwner")
                if IsValid(owner) then return owner end
                if isfunction(ent.CPPIGetOwner) then return (ent:CPPIGetOwner()) end
            end,
        },
        gamemode = {
            Name = function() return "DarkRP" end,
            IsRoleplay = function() return true end,
        },
    },
})

local function helixCharacter(ply)
    return IsValid(ply) and isfunction(ply.GetCharacter) and ply:GetCharacter() or nil
end

Integrations.Add("helix", {
    priority = 90,
    detect = function() return istable(ix) and istable(ix.currency) and isfunction(ix.currency.Get) end,
    provides = {
        economy = {
            Handles = anyOr(function(ply) return helixCharacter(ply) ~= nil end),
            Get = function(ply) return tonumber(Call(helixCharacter(ply), "GetMoney")) or 0 end,
            Format = function(amount) return ix.currency.Get(amount) end,
            Add = SERVER and function(ply, amount)
                local character = helixCharacter(ply)
                if not character or not isfunction(character.GiveMoney) then return false end
                character:GiveMoney(amount)
                return true
            end or nil,
        },
        gamemode = {
            Name = function() return "Helix" end,
            IsRoleplay = function() return true end,
        },
    },
})

local function nutCharacter(ply)
    return IsValid(ply) and isfunction(ply.getChar) and ply:getChar() or nil
end

Integrations.Add("nutscript", {
    priority = 90,
    detect = function() return istable(nut) and istable(nut.currency) and isfunction(nut.currency.get) end,
    provides = {
        economy = {
            Handles = anyOr(function(ply) return nutCharacter(ply) ~= nil end),
            Get = function(ply) return tonumber(Call(nutCharacter(ply), "getMoney")) or 0 end,
            Format = function(amount) return nut.currency.get(amount) end,
            Add = SERVER and function(ply, amount)
                local character = nutCharacter(ply)
                if not character or not isfunction(character.giveMoney) then return false end
                character:giveMoney(amount)
                return true
            end or nil,
        },
        gamemode = {
            Name = function() return "NutScript" end,
            IsRoleplay = function() return true end,
        },
    },
})

Integrations.Add("ttt", {
    priority = 80,
    detect = function() return isfunction(GetRoundState) and ROLE_TRAITOR ~= nil end,
    provides = {
        gamemode = {
            Name = function() return "Trouble in Terrorist Town" end,
            IsRoleplay = function() return false end,
            Round = function() return GetRoundState() end,
        },
    },
})

Integrations.Add("sandbox", {
    priority = -1000,
    detect = function() return true end,
    provides = {
        gamemode = {
            Name = function() return engine.ActiveGamemode and engine.ActiveGamemode() or "sandbox" end,
            IsRoleplay = function() return false end,
        },
    },
})
