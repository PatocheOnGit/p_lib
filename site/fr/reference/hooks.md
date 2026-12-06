---
description: "Tous les hooks appelés par p_lib dans Garry's Mod : prêt, joueur prêt, réglages, permissions, messages rejetés, notifications, état des joueurs, objets."
---

# Hooks

Hooks `hook.Add` standards appelés par p_lib. Ils sont protégés : une erreur dans votre fonction est journalisée et ne casse pas p_lib.

| Hook | Realm | Arguments | Retour / quand |
|---|---|---|---|
| `PLib.Ready` | sh | | p_lib et tous les addons sont chargés |
| `PLib.AddonLoaded` | sh | `id, context` | |
| `PLib.PlayerReady` | sv | `ply` | le client a chargé son Lua et reçu réglages et privilèges |
| `PLib.Config.OnChanged` | sh | `key, value, before` | |
| `PLib.Config.OnLoaded` | sv | | réglages chargés depuis la base |
| `PLib.Config.OnFullSnapshot` | cl | | tous les réglages répliqués reçus |
| `PLib.Perm.OnChanged` | sh | `ply` (serveur) / aucun (client) | privilèges modifiés |
| `PLib.Net.OnRejected` | sv | `ply, messageName, reason` | un message client a été rejeté |
| `PLib.Notify.Show` | cl | `kind, text, ns, key, args` | `true` pour remplacer l'affichage |
| `PLib.State.OnChanged` | sh | `ply, key, value, before` | |
| `PLib.Players.OnAFK` | sv | `ply, isAFK` | |
| `PLib.Input.OnHold` | cl | `state, duration, ns, label` | un maintien a commencé ou s'est terminé |
| `PLib.Input.DrawHold` | cl | `fraction, hold` | `true` pour dessiner votre propre progression |
| `PLib.Clock.OnSynced` | cl | `offset, roundTrip` | |
| `PLib.Clock.OnCountdown` | cl | `id, countdown` | |
| `PLib.Chat.Show` | cl | `ns, key, args, parts` | `true` pour remplacer l'affichage |
| `PLib.Audio.Play` | cl | `path, category` | `false` pour bloquer |
| `PLib.Web.OnRejected` | cl | `view, reason` | un message de page a été rejeté |
| `PLib.Items.Changed` | sv | `inventory` | |
| `PLib.Items.CanUse` | sv | `ply, inventory, slot, stack` | `false` pour bloquer |
| `PLib.Items.CanDestroy` | sv | `ply, inventory, slot, stack` | `false` pour bloquer |
| `PLib.Items.Synced` | cl | `inventory` | |

Les zones utilisent leurs propres écouteurs : `PLib.Zones.On("enter"/"leave", owner, fn(ply, zone))`. Les réglages aussi : `PLib.Config.OnChanged(key, owner, fn)` pour une clé.
