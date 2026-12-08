---
description: "Gameplay-Werkzeuge für Garry's Mod in p_lib: Traces, Zonen, Spielerzustand mit Sichtbarkeit (ersetzt NWVars), umbelegbare Tasten, Halten zum Interagieren, synchrone Uhr, 3D2D, Kamera."
---

# Welt und Gameplay

Fügen Sie `"world"` zu `uses` hinzu.

## Traces und räumliche Abfragen

```lua
local tr = PLib.Trace.Eye(ply, 256)                             -- worauf der Spieler schaut
local spot = PLib.Trace.FindFreeSpot(ply:GetPos(), { filter = ply, radius = 128 })
local near = PLib.Spatial.PlayersInRadius(pos, 300)
local seen = PLib.Spatial.PlayersInCone(ply:EyePos(), ply:GetAimVector(), 30, 1000)
```

Die Ergebnisse von `Trace.Line` und `Trace.Hull` sind wiederverwendete Tabellen: Kopieren Sie, was Sie behalten wollen.

## Zonen

```lua
PLib.Zones.Define("spawn", { type = "box", min = Vector(-200, -200, 0), max = Vector(200, 200, 200) })
PLib.Zones.Define("fountain", { type = "sphere", center = Vector(0, 0, 0), radius = 150 })
PLib.Zones.Define("park", { type = "prism", points = { 0, 0, 500, 0, 500, 500 }, zMin = 0, zMax = 300 })

PLib.Zones.On("enter", "my_addon", function(ply, zone) A.Notify(ply, "zone.enter", { zone = zone.id }) end)
PLib.Zones.On("leave", "my_addon", function(ply, zone) end)
```

Spieler werden in kleinen Gruppen geprüft (`p_lib.zoneInterval`); solange keine Zone existiert, läuft nichts.

## Spielerzustand mit Sichtbarkeit

Der Ersatz für NWVars: Werte gehen nur an die Spieler, die sie sehen dürfen.

```lua
PLib.State.Define("my_addon.level", { type = "int", default = 1, visibility = "all" })
PLib.State.Define("my_addon.money", { type = "int", default = 0, visibility = "self" })
PLib.State.Define("my_addon.report", { type = "string", maxLength = 64, default = "", visibility = "privilege", privilege = "my_addon.staff" })
PLib.State.Define("my_addon.emote", { type = "string", maxLength = 24, default = "", visibility = "nearby", radius = 400 })

PLib.State.Set(ply, "my_addon.level", 5)          -- Server
PLib.State.Get(ply, "my_addon.level")             -- beide Realms
hook.Add("PLib.State.OnChanged", "my_addon", function(ply, key, value, before) end)
```

| Sichtbarkeit | Wer es bekommt |
|---|---|
| `self` | nur der Spieler selbst |
| `all` | alle |
| `privilege` | Spieler mit der Berechtigung (der Besitzer nur, wenn er sie hat) |
| `nearby` | der Besitzer und Spieler innerhalb von `radius`; gelöscht, wenn sie sich entfernen |
| `none` | niemand: nur der Server |

## Eingabe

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

Spieler belegen die Taste im Menü um; der Server liest sie über userinfo. Ein Halten wird abgebrochen, wenn der Spieler sich entfernt, wegschaut oder Schaden nimmt.

## Uhr, Chat, Audio

```lua
PLib.Clock.StartCountdown("round", 300, nil, "my_addon", "round.time_left")   -- auf jedem Client synchron
PLib.Clock.Daily("restart_warning", "05:55", function() end)
PLib.Chat.Send(ply, "my_addon", "chat.welcome", { name = ply:Nick() })         -- "[c=primary]{name}[/c] joined"
PLib.Audio.PlayFor(ply, "buttons/blip1.wav")
```

Chattexte nutzen die Markierungen `[c=primary]...[/c]` oder `[c=#RRGGBB]...[/c]`; Argumente können keine Farben einschleusen.

## 3D2D, Kamera, Effekte (Client)

```lua
PLib.World3D.Label("crate_" .. ent:EntIndex(), { ent = ent, text = "Crate", offset = Vector(0, 0, 40) })
PLib.World3D.Marker("objective", { pos = pos, label = "Objective", arrow = true })
PLib.Camera.Orbit(ent, { duration = 6 })
PLib.Effects.Vignette(Color(255, 0, 0), 1)
```

## Entities und Spieler

`PLib.Entities.Spawn(class, { pos, ang, model, owner, tag, limit, lifetime, freeze })` erzeugt mit Besitzer, Limit pro Besitzer, Lebensdauer und Undo-Eintrag. `PLib.Players.Cooldown(ply, "use_crate", 30)` gibt `false` zurück, solange die Abklingzeit läuft; `PLib.Players.IsAFK(ply)` folgt `p_lib.afkSeconds`.
