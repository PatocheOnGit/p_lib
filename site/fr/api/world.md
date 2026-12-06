---
description: "API monde de p_lib pour Garry's Mod : traces, requêtes spatiales, zones, entités, état des joueurs, AFK et délais, entrées, horloge, chat, audio, 3D2D, caméra, effets."
---

# Monde

Chargé avec `uses = { "world" }`.

## PLib.Trace

| Fonction | Realm | |
|---|---|---|
| `Line(start, endpos, filter, mask)`, `Hull(start, endpos, mins, maxs, filter, mask)` | sh | table de résultat réutilisée |
| `Eye(ply, distance, filter, mask)` | sh | ce que le joueur vise |
| `LineOfSight(from, to, filter, mask)` | sh | `true` si rien ne bloque |
| `Ground(pos, maxDrop, filter)`, `Ceiling(pos, maxUp, filter)` | sh | |
| `IsFree(pos, mins, maxs, filter)` | sh | de la place pour une hull |
| `FindFreeSpot(origin, { radius, step, mins, maxs, filter, maxDrop, lineOfSight })` | sh | position libre la plus proche |
| `NavPoint(origin, radius)` | sv | point aléatoire sur le navmesh |

## PLib.Spatial

`Grid(cellSize)` → `grid:Insert(item, x, y, z)`, `Update`, `Remove`, `Query(x, y, z, radius, out)`, `Count()` ; `PlayersInRadius(pos, radius, filter)`, `PlayersInCone(origin, direction, degrees, maxDistance, filter)`, `Nearest(pos, list, n)`, `InBox(mins, maxs, classPattern)`, `Recipients(pos, radius)` ; serveur `PVS(pos)`.

## PLib.Zones

| Fonction | |
|---|---|
| `Define(id, shape, { track, data })` | `shape` : `{ type = "box", min, max }`, `{ type = "sphere", center, radius }`, `{ type = "prism", points = { x1, y1, x2, y2, ... }, zMin, zMax }` |
| `Remove(id)`, `Get(id)` | |
| `Contains(zone, pos)`, `At(pos)` | |
| `Inside(ply)`, `IsInside(ply, id)`, `PlayersIn(id)` | |
| `On("enter"/"leave", owner, fn(ply, zone))` | `zone.id`, `zone.data` |
| `Check(ply)` | force une vérification |

## PLib.Entities

`Set(ent, key, value)`, `Get(ent, key)` (métadonnées côté serveur, jamais transmises), `Owner(ent)`, `Count(owner, tag)` ; serveur `Spawn(class, { pos, ang, model, owner, tag, limit, lifetime, freeze, undo, undoName })` → `ent` ou `nil, reason`, `Lifetime(ent, seconds)`, `RemoveTagged(tag, owner)`.

## PLib.State

| Fonction | Realm | |
|---|---|---|
| `Define(key, def)` | sh | schéma + `default`, `visibility` (`self all privilege nearby none`), `privilege`, `radius` |
| `Get(ply, key)` | sh | valeur ou défaut |
| `Set(ply, key, value)` | sv | validé, groupé toutes les 50 ms |
| `CanSee(viewer, owner, key)`, `Recipients(owner, key)` | sv | |
| `SendSnapshot(viewer)`, `ScanNearby()` | sv | |

Hook : `PLib.State.OnChanged(ply, key, value, before)` des deux côtés.

## PLib.Players

`Find(text, actor)` ; serveur `Cooldown(ply, key, seconds)` (`true`, ou `false, remaining`), `ResetCooldown(ply, key)`, `SessionTime(ply)`, `IsAFK(ply)`, `Touch(ply)` ; état `p_lib.afk`, hook `PLib.Players.OnAFK(ply, afk)`.

## PLib.Input

| Fonction | Realm | |
|---|---|---|
| `Action(id, { default = KEY_X, label, help })` | sh | touche reconfigurable, lue par le serveur via userinfo |
| `KeyFor(ply, id)`, `IsDown(ply, id)`, `KeyName(id)` | sh | |
| `On("press"/"release", owner, fn(ply, id))` | sh | |
| `SetKey(id, button)`, `Conflict(id)`, `HoldProgress()` | cl | |
| `StartHold(ply, { action, duration, target, maxDistance, cancelOnMove, cancelOnDamage, onComplete, onCancel, ns, label })`, `CancelHold(ply, reason)` | sv | |

Le hook `PLib.Input.DrawHold` remplace la barre de progression.

## PLib.Clock

`ParseHHMM(text)`, `NextDaily(hhmm, now)`, `Remaining(id)`, `ServerTime()` ; serveur `StartCountdown(id, seconds, recipients, ns, label)`, `StopCountdown(id, recipients)`, `Daily(id, "HH:MM", fn)`, `CancelDaily(id)` ; client `Sync(samples)` (décalage d'horloge mesuré par des requêtes).

## PLib.Chat

`Parse(template, args)` → segments ; serveur `Send(recipients, ns, key, args)`, `Broadcast(ns, key, args)` ; client `Show(ns, key, args)`, hook `PLib.Chat.Show`. Marqueurs : `[c=primary]...[/c]`, `[c=#RRGGBB]...[/c]`.

## PLib.Audio

`IsValidPath(path)`, `IsAllowedURL(url)` ; serveur `PlayFor(recipients, path, opts)` ; client `Play(path, opts)`, `Play3D(path, pos, opts)`, `Loop(id, path, ent, opts)`, `StopLoop(id, fade)`, `Stream(url, opts, callback)` (hôtes dans `p_lib.audioDomains`). Préférences de volume `p_lib_volume_ui`, `p_lib_volume_effects`, `p_lib_volume_music`.

## PLib.Diag

`NetReport(limit)`, `ProfileHooks(seconds, callback)` ; commandes `p_lib profile [secondes]`, `p_lib netstats` ; erreurs des clients signalées dans la console du serveur quand `p_lib.clientDiagnostics` est activé.

## PLib.World3D (client)

`Label(id, { ent or pos, offset, text (chaîne ou fonction), color, scale, maxDistance, occlude })`, `RemoveLabel(id)`, `Marker(id, { ent or pos, label, color, arrow, maxDistance })`, `RemoveMarker(id)` ; aides `EdgePoint(x, y, visible, w, h, margin)`, `FadeAlpha(distance, maxDistance, fadeStart)`.

## PLib.Camera (client)

`Play({ points, duration, target, ease, fov, onDone })`, `Orbit(target, { radius, height, segments, duration, ease, onDone })`, `Stop()`, `IsPlaying()`, `Shake(amplitude, frequency, duration, radius)` ; partagés `FindShot(target, opts)`, `OrbitPoints(center, radius, height, count)`.

## PLib.Effects (client)

`Material(name, shader, params)`, `Additive(name, texture)`, `Burst(pos, spec)`, `Flash(color, duration)`, `Vignette(color, duration, size)`.
