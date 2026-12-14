---
url: https://patocheongit.github.io/p_lib/api/world.md
description: >-
  p_lib world API for Garry's Mod: traces, spatial queries, zones, entities,
  player state, AFK and cooldowns, input, clock, chat, audio, 3D2D, camera,
  effects.
---

# World

Loaded with `uses = { "world" }`.

## PLib.Trace

| Function | Realm | |
|---|---|---|
| `Line(start, endpos, filter, mask)`, `Hull(start, endpos, mins, maxs, filter, mask)` | sh | reused result table |
| `Eye(ply, distance, filter, mask)` | sh | what the player aims at |
| `LineOfSight(from, to, filter, mask)` | sh | `true` if nothing blocks |
| `Ground(pos, maxDrop, filter)`, `Ceiling(pos, maxUp, filter)` | sh | |
| `IsFree(pos, mins, maxs, filter)` | sh | room for a hull |
| `FindFreeSpot(origin, { radius, step, mins, maxs, filter, maxDrop, lineOfSight })` | sh | nearest free position |
| `NavPoint(origin, radius)` | sv | random point on the navmesh |

## PLib.Spatial

`Grid(cellSize)` → `grid:Insert(item, x, y, z)`, `Update`, `Remove`, `Query(x, y, z, radius, out)`, `Count()` ; `PlayersInRadius(pos, radius, filter)`, `PlayersInCone(origin, direction, degrees, maxDistance, filter)`, `Nearest(pos, list, n)`, `InBox(mins, maxs, classPattern)`, `Recipients(pos, radius)` ; server `PVS(pos)`.

## PLib.Zones

| Function | |
|---|---|
| `Define(id, shape, { track, data })` | `shape`: `{ type = "box", min, max }`, `{ type = "sphere", center, radius }`, `{ type = "prism", points = { x1, y1, x2, y2, ... }, zMin, zMax }` |
| `Remove(id)`, `Get(id)` | |
| `Contains(zone, pos)`, `At(pos)` | |
| `Inside(ply)`, `IsInside(ply, id)`, `PlayersIn(id)` | |
| `On("enter"/"leave", owner, fn(ply, zone))` | `zone.id`, `zone.data` |
| `Check(ply)` | force a check |

## PLib.Entities

`Set(ent, key, value)`, `Get(ent, key)` (server-side metadata, never networked), `Owner(ent)`, `Count(owner, tag)` ; server `Spawn(class, { pos, ang, model, owner, tag, limit, lifetime, freeze, undo, undoName })` → `ent` or `nil, reason`, `Lifetime(ent, seconds)`, `RemoveTagged(tag, owner)`.

## PLib.State

| Function | Realm | |
|---|---|---|
| `Define(key, def)` | sh | schema + `default`, `visibility` (`self all privilege nearby none`), `privilege`, `radius` |
| `Get(ply, key)` | sh | value or default |
| `Set(ply, key, value)` | sv | validated, batched every 50 ms |
| `CanSee(viewer, owner, key)`, `Recipients(owner, key)` | sv | |
| `SendSnapshot(viewer)`, `ScanNearby()` | sv | |

Hook: `PLib.State.OnChanged(ply, key, value, before)` on both realms.

## PLib.Players

`Find(text, actor)` ; server `Cooldown(ply, key, seconds)` (`true`, or `false, remaining`), `ResetCooldown(ply, key)`, `SessionTime(ply)`, `IsAFK(ply)`, `Touch(ply)` ; state `p_lib.afk`, hook `PLib.Players.OnAFK(ply, afk)`.

## PLib.Input

| Function | Realm | |
|---|---|---|
| `Action(id, { default = KEY_X, label, help })` | sh | rebindable key, read by the server through userinfo |
| `KeyFor(ply, id)`, `IsDown(ply, id)`, `KeyName(id)` | sh | |
| `On("press"/"release", owner, fn(ply, id))` | sh | |
| `SetKey(id, button)`, `Conflict(id)`, `HoldProgress()` | cl | |
| `StartHold(ply, { action, duration, target, maxDistance, cancelOnMove, cancelOnDamage, onComplete, onCancel, ns, label })`, `CancelHold(ply, reason)` | sv | |

Hook `PLib.Input.DrawHold` replaces the progress bar.

## PLib.Clock

`ParseHHMM(text)`, `NextDaily(hhmm, now)`, `Remaining(id)`, `ServerTime()` ; server `StartCountdown(id, seconds, recipients, ns, label)`, `StopCountdown(id, recipients)`, `Daily(id, "HH:MM", fn)`, `CancelDaily(id)` ; client `Sync(samples)` (clock offset measured by requests).

## PLib.Chat

`Parse(template, args)` → segments ; server `Send(recipients, ns, key, args)`, `Broadcast(ns, key, args)` ; client `Show(ns, key, args)`, hook `PLib.Chat.Show`. Markers: `[c=primary]...[/c]`, `[c=#RRGGBB]...[/c]`.

## PLib.Audio

`IsValidPath(path)`, `IsAllowedURL(url)` ; server `PlayFor(recipients, path, opts)` ; client `Play(path, opts)`, `Play3D(path, pos, opts)`, `Loop(id, path, ent, opts)`, `StopLoop(id, fade)`, `Stream(url, opts, callback)` (hosts in `p_lib.audioDomains`). Volume preferences `p_lib_volume_ui`, `p_lib_volume_effects`, `p_lib_volume_music`.

## PLib.Diag

`NetReport(limit)`, `ProfileHooks(seconds, callback)` ; commands `p_lib profile [seconds]`, `p_lib netstats` ; client errors reported to the server console when `p_lib.clientDiagnostics`.

## PLib.World3D (client)

`Label(id, { ent or pos, offset, text (string or function), color, scale, maxDistance, occlude })`, `RemoveLabel(id)`, `Marker(id, { ent or pos, label, color, arrow, maxDistance })`, `RemoveMarker(id)` ; helpers `EdgePoint(x, y, visible, w, h, margin)`, `FadeAlpha(distance, maxDistance, fadeStart)`.

## PLib.Camera (client)

`Play({ points, duration, target, ease, fov, onDone })`, `Orbit(target, { radius, height, segments, duration, ease, onDone })`, `Stop()`, `IsPlaying()`, `Shake(amplitude, frequency, duration, radius)` ; shared `FindShot(target, opts)`, `OrbitPoints(center, radius, height, count)`.

## PLib.Effects (client)

`Material(name, shader, params)`, `Additive(name, texture)`, `Burst(pos, spec)`, `Flash(color, duration)`, `Vignette(color, duration, size)`.
