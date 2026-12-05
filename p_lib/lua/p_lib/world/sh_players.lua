local Players = { joined = setmetatable({}, { __mode = "k" }), cooldowns = setmetatable({}, { __mode = "k" }), activity = setmetatable({}, { __mode = "k" }), afk = setmetatable({}, { __mode = "k" }) }
PLib.Players = Players

Players.Find = PLib.Commands.FindPlayer

PLib.Self.Config.Define("afkSeconds", { category = "world", type = "int", default = 300, min = 0, max = 86400, replicated = true })
PLib.State.Define("p_lib.afk", { type = "bool", default = false, visibility = "all" })

if SERVER then
    function Players.Cooldown(ply, key, seconds)
        local list = Players.cooldowns[ply]
        if not list then
            list = {}
            Players.cooldowns[ply] = list
        end
        local now = CurTime()
        local readyAt = list[key]
        if readyAt and readyAt > now then return false, readyAt - now end
        list[key] = now + seconds
        return true, 0
    end

    function Players.ResetCooldown(ply, key)
        local list = Players.cooldowns[ply]
        if list then list[key] = nil end
    end

    function Players.SessionTime(ply)
        local joined = Players.joined[ply]
        return joined and (CurTime() - joined) or 0
    end

    function Players.IsAFK(ply)
        return Players.afk[ply] == true
    end

    function Players.Touch(ply)
        Players.activity[ply] = CurTime()
        if Players.afk[ply] then
            Players.afk[ply] = nil
            PLib.State.Set(ply, "p_lib.afk", false)
            PLib.Util.RunHook("PLib.Players.OnAFK", ply, false)
        end
    end

    local lastButtons = setmetatable({}, { __mode = "k" })

    hook.Add("StartCommand", "PLib.Players", function(ply, cmd)
        if PLib.Config.Get("p_lib.afkSeconds") == 0 or ply:IsBot() then return end
        local buttons = cmd:GetButtons()
        if buttons ~= lastButtons[ply] or cmd:GetMouseX() ~= 0 or cmd:GetMouseY() ~= 0 then
            lastButtons[ply] = buttons
            Players.Touch(ply)
        end
    end)

    hook.Add("PlayerInitialSpawn", "PLib.Players", function(ply)
        Players.joined[ply] = CurTime()
        Players.activity[ply] = CurTime()
    end)

    hook.Add("PlayerSay", "PLib.Players.Activity", function(ply)
        Players.Touch(ply)
    end)

    function Players.CheckAFK()
        local limit = PLib.Config.Get("p_lib.afkSeconds")
        if limit == 0 then return end
        local now = CurTime()
        for _, ply in player.Iterator() do
            if IsValid(ply) and not ply:IsBot() and not Players.afk[ply] then
                local last = Players.activity[ply] or now
                if now - last >= limit then
                    Players.afk[ply] = true
                    PLib.State.Set(ply, "p_lib.afk", true)
                    PLib.Util.RunHook("PLib.Players.OnAFK", ply, true)
                end
            end
        end
    end

    timer.Create("PLib.Players.AFK", 5, 0, Players.CheckAFK)
end
