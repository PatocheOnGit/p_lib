---
url: https://patocheongit.github.io/p_lib/guide/world.md
description: >-
  Garry's Mod gameplay tools in p_lib: traces, zones, per-player state with
  visibility (replaces NWVars), rebindable keys, hold-to-interact, synced clock,
  3D2D, camera.
---

# World and gameplay

Add `"world"` to `uses`.

## Traces and spatial queries

```lua
local tr = PLib.Trace.Eye(ply, 256)                             -- what the player looks at
local spot = PLib.Trace.FindFreeSpot(ply:GetPos(), { filter = ply, radius = 128 })
local near = PLib.Spatial.PlayersInRadius(pos, 300)
local seen = PLib.Spatial.PlayersInCone(ply:EyePos(), ply:GetAimVector(), 30, 1000)
```

Results of `Trace.Line` and `Trace.Hull` are reused tables: copy what you keep.

## Zones

```lua
PLib.Zones.Define("spawn", { type = "box", min = Vector(-200, -200, 0), max = Vector(200, 200, 200) })
PLib.Zones.Define("fountain", { type = "sphere", center = Vector(0, 0, 0), radius = 150 })
PLib.Zones.Define("park", { type = "prism", points = { 0, 0, 500, 0, 500, 500 }, zMin = 0, zMax = 300 })

PLib.Zones.On("enter", "my_addon", function(ply, zone) A.Notify(ply, "zone.enter", { zone = zone.id }) end)
PLib.Zones.On("leave", "my_addon", function(ply, zone) end)
```

Players are checked a few at a time (`p_lib.zoneInterval`); nothing runs while no zone exists.

## Player state with visibility

The replacement for NWVars: values are sent only to the players allowed to see them.

```lua
PLib.State.Define("my_addon.level", { type = "int", default = 1, visibility = "all" })
PLib.State.Define("my_addon.money", { type = "int", default = 0, visibility = "self" })
PLib.State.Define("my_addon.report", { type = "string", maxLength = 64, default = "", visibility = "privilege", privilege = "my_addon.staff" })
PLib.State.Define("my_addon.emote", { type = "string", maxLength = 24, default = "", visibility = "nearby", radius = 400 })

PLib.State.Set(ply, "my_addon.level", 5)          -- server
PLib.State.Get(ply, "my_addon.level")             -- both realms
hook.Add("PLib.State.OnChanged", "my_addon", function(ply, key, value, before) end)
```

| Visibility | Who receives it |
|---|---|
| `self` | the player only |
| `all` | everyone |
| `privilege` | players with the privilege (not the owner unless they have it) |
| `nearby` | the owner and players within `radius`; erased when they move away |
| `none` | nobody: server only |

## Input

```lua
PLib.Input.Action("my_addon.interact", { default = KEY_G, label = "my_addon.keys.interact" })

PLib.Input.On("press", "my_addon", function(ply, id)
    if id ~= "my_addon.interact" then return end
    PLib.Input.StartHold(ply, {
        action = id, duration = 2, target = ent, maxDistance = 128,
        ns = "my_addon", label = "hold.opening",
        onComplete = function(p) openCrate(p, ent) end,
        onCancel = function(p, reason) end,
    })
end)
```

Players rebind the key in the hub; the server reads it through userinfo. Holds are cancelled when the player moves away, looks away or takes damage.

## Clock, chat, audio

```lua
PLib.Clock.StartCountdown("round", 300, nil, "my_addon", "round.time_left")   -- synced on every client
PLib.Clock.Daily("restart_warning", "05:55", function() end)
PLib.Chat.Send(ply, "my_addon", "chat.welcome", { name = ply:Nick() })         -- "[c=primary]{name}[/c] joined"
PLib.Audio.PlayFor(ply, "buttons/blip1.wav")
```

Chat phrases use `[c=primary]...[/c]` or `[c=#RRGGBB]...[/c]` markers; arguments cannot inject colors.

## 3D2D, camera, effects (client)

```lua
PLib.World3D.Label("crate_" .. ent:EntIndex(), { ent = ent, text = "Crate", offset = Vector(0, 0, 40) })
PLib.World3D.Marker("objective", { pos = pos, label = "Objective", arrow = true })
PLib.Camera.Orbit(ent, { duration = 6 })
PLib.Effects.Vignette(Color(255, 0, 0), 1)
```

## Entities and players

`PLib.Entities.Spawn(class, { pos, ang, model, owner, tag, limit, lifetime, freeze })` spawns with an owner, a per-owner limit, a lifetime and an undo entry. `PLib.Players.Cooldown(ply, "use_crate", 30)` returns `false` while the cooldown runs; `PLib.Players.IsAFK(ply)` follows `p_lib.afkSeconds`.
