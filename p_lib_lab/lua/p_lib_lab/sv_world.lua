local A = PLib.Get("p_lib_lab")
local Zones, State, Input, Clock, Chat, Entities, Trace = PLib.Zones, PLib.State, PLib.Input, PLib.Clock, PLib.Chat, PLib.Entities, PLib.Trace

A.Net.Answer("world", function(ply, data)
    local action = data.action
    if action == "countdown" then
        Clock.StartCountdown("p_lib_lab.test", 30, { ply }, "p_lib_lab", "world.countdown")
        return true, { value = "started" }
    elseif action == "chat" then
        Chat.Send(ply, "p_lib_lab", "world.chat", { name = ply:Nick() })
        return true, { value = "sent" }
    elseif action == "state" then
        State.Set(ply, "p_lib_lab.score", 42)
        State.Set(ply, "p_lib_lab.secret", "s3cret")
        State.Set(ply, "p_lib_lab.staffnote", "note")
        State.Set(ply, "p_lib_lab.hidden", true)
        return true, { value = "set" }
    elseif action == "spot" then
        local spot = Trace.FindFreeSpot(ply:GetPos(), { filter = ply })
        return true, { value = spot and string.format("%d %d %d", spot.x, spot.y, spot.z) or "none" }
    end
    return false, "unknown action"
end)

Zones.On("enter", "p_lib_lab", function(ply, zone)
    if string.sub(zone.id, 1, 9) == "p_lib_lab" then A.Notify(ply, "world.zone_enter", { zone = zone.id }) end
end)

Zones.On("leave", "p_lib_lab", function(ply, zone)
    if string.sub(zone.id, 1, 9) == "p_lib_lab" then A.Notify(ply, "world.zone_leave", { zone = zone.id }) end
end)

Input.On("press", "p_lib_lab", function(ply, id)
    if id ~= "p_lib_lab.interact" or not PLib.Perm.Has(ply, "p_lib_lab.use") then return end
    local tr = Trace.Eye(ply, 128)
    local target = tr.Entity
    if not IsValid(target) or target:IsWorld() then return end
    Input.StartHold(ply, {
        action = id,
        duration = 2,
        target = target,
        ns = "p_lib_lab",
        label = "world.hold",
        onComplete = function(who)
            A.Notify(who, "world.hold_done")
            State.Set(who, "p_lib_lab.score", State.Get(who, "p_lib_lab.score") + 1)
        end,
        onCancel = function(who, reason) A.Notify(who, "world.hold_cancel", { reason = reason }) end,
    })
end)

A.Commands.Add("demo_zone", {
    privilege = "use",
    help = "commands.demo",
    args = { { "radius", "int", min = 32, max = 2048, optional = true, default = 160 } },
    run = function(ctx, args)
        local actor = ctx.actor
        if not IsValid(actor) then return end
        local id = "p_lib_lab.zone." .. actor:UserID()
        Zones.Define(id, { type = "sphere", center = actor:GetPos(), radius = args.radius })
        ctx:Reply("world.zone_created", { zone = id, radius = args.radius })
    end,
})

A.Commands.Add("demo_spawn", {
    privilege = "use",
    help = "commands.demo",
    run = function(ctx)
        local actor = ctx.actor
        if not IsValid(actor) then return end
        local tr = Trace.Eye(actor, 512)
        local ent, err = Entities.Spawn("prop_physics", {
            model = "models/props_junk/wood_crate001a.mdl",
            pos = tr.HitPos + tr.HitNormal * 24,
            owner = actor,
            tag = "p_lib_lab.crate",
            limit = 3,
            lifetime = 60,
        })
        ctx:Reply(ent and "world.spawned" or "world.spawn_failed", { reason = err or "" })
    end,
})

A.Commands.Add("demo_countdown", {
    privilege = "use",
    help = "commands.demo",
    args = { { "seconds", "int", min = 1, max = 600, optional = true, default = 10 } },
    run = function(ctx, args)
        Clock.StartCountdown("p_lib_lab.demo", args.seconds, nil, "p_lib_lab", "world.countdown")
    end,
})

A.Commands.Add("demo_chat", {
    privilege = "use",
    help = "commands.demo",
    run = function(ctx)
        Chat.Broadcast("p_lib_lab", "world.chat", { name = IsValid(ctx.actor) and ctx.actor:Nick() or "Console" })
    end,
})

A.Commands.Add("demo_sound", {
    privilege = "use",
    help = "commands.demo",
    run = function(ctx)
        if IsValid(ctx.actor) then PLib.Audio.PlayFor(ctx.actor, "buttons/button14.wav", { category = "ui" }) end
    end,
})

A.Commands.Add("demo_clear", {
    privilege = "use",
    help = "commands.demo",
    run = function(ctx)
        if IsValid(ctx.actor) then Zones.Remove("p_lib_lab.zone." .. ctx.actor:UserID()) end
        Entities.RemoveTagged("p_lib_lab.crate", IsValid(ctx.actor) and ctx.actor or nil)
    end,
})
