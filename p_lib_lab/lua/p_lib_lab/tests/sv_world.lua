local Suite = PLib.Test.Suite

local function bots()
    return player.GetBots and player.GetBots() or {}
end

Suite("p_lib_lab", "server.trace", { realm = "server" }, function(t)
    local bot = bots()[1]
    local origin = IsValid(bot) and bot:GetPos() or Vector(0, 0, 0)
    local ground = PLib.Trace.Ground(origin + Vector(0, 0, 32), 512)
    t:Check("ground below a player", ground ~= nil and math.abs(ground.z - origin.z) < 40, ground)
    local spot = PLib.Trace.FindFreeSpot(origin, { filter = bot })
    t:Check("free spot found", spot ~= nil)
    if spot then t:Check("free spot is free", PLib.Trace.IsFree(spot, nil, nil, bot)) end
    t:Check("ceiling measured", PLib.Trace.Ceiling(origin + Vector(0, 0, 32), 8192) > 0)
end)

Suite("p_lib_lab", "server.zones_tracking", { realm = "server" }, function(t)
    local bot = bots()[1]
    if not t:Check("a bot is present", IsValid(bot)) then return end
    local Z = PLib.Zones
    local events = {}
    Z.On("enter", "lab.test", function(ply, zone) if ply == bot then events[#events + 1] = "enter:" .. zone.id end end)
    Z.On("leave", "lab.test", function(ply, zone) if ply == bot then events[#events + 1] = "leave:" .. zone.id end end)
    local pos = bot:GetPos()
    Z.Define("p_lib_lab.track", { type = "sphere", center = pos, radius = 64 })
    Z.Check(bot)
    t:Check("enter fired", events[1] == "enter:p_lib_lab.track", events)
    t:Check("inside", Z.IsInside(bot, "p_lib_lab.track") and #Z.PlayersIn("p_lib_lab.track") >= 1)
    Z.Remove("p_lib_lab.track")
    t:Check("leave fired on removal", events[2] == "leave:p_lib_lab.track", events)
    Z.events:Off("enter", "lab.test")
    Z.events:Off("leave", "lab.test")
end)

Suite("p_lib_lab", "server.state", { realm = "server" }, function(t)
    local S = PLib.State
    local bot = bots()[1]
    if not t:Check("a bot is present", IsValid(bot)) then return end
    t:Check("set", S.Set(bot, "p_lib_lab.score", 5) and S.Get(bot, "p_lib_lab.score") == 5)
    t:Check("schema enforced", not S.Set(bot, "p_lib_lab.score", -1) and S.Get(bot, "p_lib_lab.score") == 5)
    S.Set(bot, "p_lib_lab.score", nil)
    t:Equal("nil resets to default", S.Get(bot, "p_lib_lab.score"), 0)
    local other = bots()[2]
    if IsValid(other) then
        t:Check("privileged state hidden from regular players", not S.CanSee(other, bot, "p_lib_lab.staffnote") or other:IsSuperAdmin())
        t:Check("self state hidden from others", not S.CanSee(other, bot, "p_lib_lab.secret"))
    end
end)

Suite("p_lib_lab", "server.players", { realm = "server" }, function(t)
    local P = PLib.Players
    local bot = bots()[1]
    if not t:Check("a bot is present", IsValid(bot)) then return end
    local ok = P.Cooldown(bot, "lab.test", 5)
    local again, remaining = P.Cooldown(bot, "lab.test", 5)
    t:Check("cooldown", ok and not again and remaining > 0)
    P.ResetCooldown(bot, "lab.test")
    t:Check("cooldown reset", P.Cooldown(bot, "lab.test", 5))
    t:Check("session time", P.SessionTime(bot) >= 0)
    t:Check("find", P.Find("#" .. bot:UserID()) == bot)
end)

Suite("p_lib_lab", "server.entities", { realm = "server" }, function(t)
    local E = PLib.Entities
    local bot = bots()[1]
    local before = E.Count(bot, "p_lib_lab.test")
    local ent, err = E.Spawn("prop_physics", { model = "models/props_junk/wood_crate001a.mdl", pos = Vector(0, 0, 4096), owner = bot, tag = "p_lib_lab.test", limit = 1, freeze = true, undo = false })
    if not t:Check("spawned", IsValid(ent), err) then return end
    t:Equal("count", E.Count(bot, "p_lib_lab.test"), before + 1)
    t:Check("limit", select(2, E.Spawn("prop_physics", { owner = bot, tag = "p_lib_lab.test", limit = 1 })) == "limit")
    t:Check("tag", E.Get(ent, "p_lib.tag") == "p_lib_lab.test")
    if IsValid(bot) then t:Check("owner", E.Owner(ent) == bot) end
    t:Equal("remove tagged", E.RemoveTagged("p_lib_lab.test", bot), 1)
    t:Wait(0.1)
    t:Equal("count after removal", E.Count(bot, "p_lib_lab.test"), before)
end)

Suite("p_lib_lab", "server.clock_daily", { realm = "server" }, function(t)
    local C = PLib.Clock
    local fired = 0
    C.Daily("p_lib_lab.test", "03:00", function() fired = fired + 1 end)
    local first = C.daily["p_lib_lab.test"].at
    C.CheckDaily(first - 1)
    t:Equal("not before", fired, 0)
    C.CheckDaily(first + 1)
    C.CheckDaily(first + 2)
    t:Equal("fires once", fired, 1)
    t:Check("rescheduled tomorrow", C.daily["p_lib_lab.test"].at >= first + 86000)
    C.CancelDaily("p_lib_lab.test")
end)

Suite("p_lib_lab", "server.diag", { realm = "server" }, function(t)
    local report = PLib.Diag.NetReport(50)
    t:Check("network stats collected", #report > 0, #report)
    local hit = false
    hook.Add("PLib.Lab.ProfileProbe", "probe", function() hit = true end)
    local rows
    PLib.Diag.ProfileHooks(0.2, function(r) rows = r end)
    hook.Run("PLib.Lab.ProfileProbe")
    t:Wait(0.4)
    hook.Remove("PLib.Lab.ProfileProbe", "probe")
    t:Check("profiled hook still runs", hit)
    local found = false
    for _, row in ipairs(rows or {}) do
        if string.find(row.hook, "PLib.Lab.ProfileProbe", 1, true) then found = true end
    end
    t:Check("profiler saw the hook", found)
end)
