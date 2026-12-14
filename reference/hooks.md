---
url: https://patocheongit.github.io/p_lib/reference/hooks.md
description: >-
  Every hook called by p_lib in Garry's Mod: ready, player ready, settings,
  permissions, rejected messages, notifications, player state, items.
---

# Hooks

Standard `hook.Add` hooks called by p_lib. They are protected: an error in your function is logged and does not break p_lib.

| Hook | Realm | Arguments | Return |
|---|---|---|---|
| `PLib.Ready` | sh | | p_lib and every addon are loaded |
| `PLib.AddonLoaded` | sh | `id, context` | |
| `PLib.PlayerReady` | sv | `ply` | the client loaded its Lua and received settings and privileges |
| `PLib.Config.OnChanged` | sh | `key, value, before` | |
| `PLib.Config.OnLoaded` | sv | | settings loaded from the database |
| `PLib.Config.OnFullSnapshot` | cl | | every replicated setting received |
| `PLib.Perm.OnChanged` | sh | `ply` (server) / none (client) | privileges changed |
| `PLib.Net.OnRejected` | sv | `ply, messageName, reason` | a client message was dropped |
| `PLib.Notify.Show` | cl | `kind, text, ns, key, args` | `true` to replace the display |
| `PLib.State.OnChanged` | sh | `ply, key, value, before` | |
| `PLib.Players.OnAFK` | sv | `ply, isAFK` | |
| `PLib.Input.OnHold` | cl | `state, duration, ns, label` | a hold started or ended |
| `PLib.Input.DrawHold` | cl | `fraction, hold` | `true` to draw your own progress |
| `PLib.Clock.OnSynced` | cl | `offset, roundTrip` | |
| `PLib.Clock.OnCountdown` | cl | `id, countdown` | |
| `PLib.Chat.Show` | cl | `ns, key, args, parts` | `true` to replace the display |
| `PLib.Audio.Play` | cl | `path, category` | `false` to block |
| `PLib.Web.OnRejected` | cl | `view, reason` | a page message was dropped |
| `PLib.Items.Changed` | sv | `inventory` | |
| `PLib.Items.CanUse` | sv | `ply, inventory, slot, stack` | `false` to block |
| `PLib.Items.CanDestroy` | sv | `ply, inventory, slot, stack` | `false` to block |
| `PLib.Items.Synced` | cl | `inventory` | |

Zones use their own listeners: `PLib.Zones.On("enter"/"leave", owner, fn(ply, zone))`. Settings too: `PLib.Config.OnChanged(key, owner, fn)` for one key.
