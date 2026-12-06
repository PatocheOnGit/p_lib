---
description: "Outils de gameplay Garry's Mod dans p_lib : traces, zones, état par joueur avec visibilité (remplace les NWVars), touches reconfigurables, maintien pour interagir, horloge synchronisée, 3D2D, caméra."
---

# Monde et gameplay

Ajoutez `"world"` à `uses`.

## Traces et requêtes spatiales

```lua
local tr = PLib.Trace.Eye(ply, 256)                             -- ce que le joueur regarde
local spot = PLib.Trace.FindFreeSpot(ply:GetPos(), { filter = ply, radius = 128 })
local near = PLib.Spatial.PlayersInRadius(pos, 300)
local seen = PLib.Spatial.PlayersInCone(ply:EyePos(), ply:GetAimVector(), 30, 1000)
```

Les résultats de `Trace.Line` et `Trace.Hull` sont des tables réutilisées : copiez ce que vous gardez.

## Zones

```lua
PLib.Zones.Define("spawn", { type = "box", min = Vector(-200, -200, 0), max = Vector(200, 200, 200) })
PLib.Zones.Define("fountain", { type = "sphere", center = Vector(0, 0, 0), radius = 150 })
PLib.Zones.Define("park", { type = "prism", points = { 0, 0, 500, 0, 500, 500 }, zMin = 0, zMax = 300 })

PLib.Zones.On("enter", "my_addon", function(ply, zone) A.Notify(ply, "zone.enter", { zone = zone.id }) end)
PLib.Zones.On("leave", "my_addon", function(ply, zone) end)
```

Les joueurs sont vérifiés quelques-uns à la fois (`p_lib.zoneInterval`) ; rien ne tourne tant qu'aucune zone n'existe.

## État des joueurs avec visibilité

Le remplaçant des NWVars : les valeurs ne sont envoyées qu'aux joueurs autorisés à les voir.

```lua
PLib.State.Define("my_addon.level", { type = "int", default = 1, visibility = "all" })
PLib.State.Define("my_addon.money", { type = "int", default = 0, visibility = "self" })
PLib.State.Define("my_addon.report", { type = "string", maxLength = 64, default = "", visibility = "privilege", privilege = "my_addon.staff" })
PLib.State.Define("my_addon.emote", { type = "string", maxLength = 24, default = "", visibility = "nearby", radius = 400 })

PLib.State.Set(ply, "my_addon.level", 5)          -- serveur
PLib.State.Get(ply, "my_addon.level")             -- les deux côtés
hook.Add("PLib.State.OnChanged", "my_addon", function(ply, key, value, before) end)
```

| Visibilité | Qui la reçoit |
|---|---|
| `self` | le joueur seulement |
| `all` | tout le monde |
| `privilege` | les joueurs qui ont le privilège (pas le propriétaire s'il ne l'a pas) |
| `nearby` | le propriétaire et les joueurs à moins de `radius` ; effacée quand ils s'éloignent |
| `none` | personne : serveur uniquement |

## Entrées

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

Les joueurs changent la touche dans le menu ; le serveur la lit via userinfo. Un maintien est annulé quand le joueur s'éloigne, détourne le regard ou prend des dégâts.

## Horloge, chat, audio

```lua
PLib.Clock.StartCountdown("round", 300, nil, "my_addon", "round.time_left")   -- synchronisé sur chaque client
PLib.Clock.Daily("restart_warning", "05:55", function() end)
PLib.Chat.Send(ply, "my_addon", "chat.welcome", { name = ply:Nick() })         -- "[c=primary]{name}[/c] joined"
PLib.Audio.PlayFor(ply, "buttons/blip1.wav")
```

Les phrases de chat utilisent les marqueurs `[c=primary]...[/c]` ou `[c=#RRGGBB]...[/c]` ; les arguments ne peuvent pas injecter de couleurs.

## 3D2D, caméra, effets (client)

```lua
PLib.World3D.Label("crate_" .. ent:EntIndex(), { ent = ent, text = "Crate", offset = Vector(0, 0, 40) })
PLib.World3D.Marker("objective", { pos = pos, label = "Objective", arrow = true })
PLib.Camera.Orbit(ent, { duration = 6 })
PLib.Effects.Vignette(Color(255, 0, 0), 1)
```

## Entités et joueurs

`PLib.Entities.Spawn(class, { pos, ang, model, owner, tag, limit, lifetime, freeze })` fait apparaître une entité avec un propriétaire, une limite par propriétaire, une durée de vie et une entrée d'annulation. `PLib.Players.Cooldown(ply, "use_crate", 30)` renvoie `false` tant que le délai court ; `PLib.Players.IsAFK(ply)` suit `p_lib.afkSeconds`.
