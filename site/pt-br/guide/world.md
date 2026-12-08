---
description: "Ferramentas de gameplay do Garry's Mod no p_lib: traces, zonas, estado por jogador com visibilidade (substitui as NWVars), teclas configuráveis, segurar para interagir, relógio sincronizado, 3D2D, câmera."
---

# Mundo e gameplay

Adicione `"world"` em `uses`.

## Traces e consultas espaciais

```lua
local tr = PLib.Trace.Eye(ply, 256)                             -- para o que o jogador está olhando
local spot = PLib.Trace.FindFreeSpot(ply:GetPos(), { filter = ply, radius = 128 })
local near = PLib.Spatial.PlayersInRadius(pos, 300)
local seen = PLib.Spatial.PlayersInCone(ply:EyePos(), ply:GetAimVector(), 30, 1000)
```

Os resultados de `Trace.Line` e `Trace.Hull` são tabelas reaproveitadas: copie o que for guardar.

## Zonas

```lua
PLib.Zones.Define("spawn", { type = "box", min = Vector(-200, -200, 0), max = Vector(200, 200, 200) })
PLib.Zones.Define("fountain", { type = "sphere", center = Vector(0, 0, 0), radius = 150 })
PLib.Zones.Define("park", { type = "prism", points = { 0, 0, 500, 0, 500, 500 }, zMin = 0, zMax = 300 })

PLib.Zones.On("enter", "my_addon", function(ply, zone) A.Notify(ply, "zone.enter", { zone = zone.id }) end)
PLib.Zones.On("leave", "my_addon", function(ply, zone) end)
```

Os jogadores são verificados alguns de cada vez (`p_lib.zoneInterval`); nada roda enquanto não existir zona.

## Estado do jogador com visibilidade

O substituto das NWVars: os valores só vão para os jogadores autorizados a vê-los.

```lua
PLib.State.Define("my_addon.level", { type = "int", default = 1, visibility = "all" })
PLib.State.Define("my_addon.money", { type = "int", default = 0, visibility = "self" })
PLib.State.Define("my_addon.report", { type = "string", maxLength = 64, default = "", visibility = "privilege", privilege = "my_addon.staff" })
PLib.State.Define("my_addon.emote", { type = "string", maxLength = 24, default = "", visibility = "nearby", radius = 400 })

PLib.State.Set(ply, "my_addon.level", 5)          -- servidor
PLib.State.Get(ply, "my_addon.level")             -- os dois realms
hook.Add("PLib.State.OnChanged", "my_addon", function(ply, key, value, before) end)
```

| Visibilidade | Quem recebe |
|---|---|
| `self` | só o próprio jogador |
| `all` | todos |
| `privilege` | jogadores com o privilégio (o dono só se tiver) |
| `nearby` | o dono e os jogadores dentro de `radius`; apagado quando se afastam |
| `none` | ninguém: só o servidor |

## Entrada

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

Os jogadores trocam a tecla no menu; o servidor a lê pelo userinfo. O segurar é cancelado quando o jogador se afasta, desvia o olhar ou leva dano.

## Relógio, chat, áudio

```lua
PLib.Clock.StartCountdown("round", 300, nil, "my_addon", "round.time_left")   -- sincronizado em todos os clientes
PLib.Clock.Daily("restart_warning", "05:55", function() end)
PLib.Chat.Send(ply, "my_addon", "chat.welcome", { name = ply:Nick() })         -- "[c=primary]{name}[/c] joined"
PLib.Audio.PlayFor(ply, "buttons/blip1.wav")
```

As frases de chat usam marcadores `[c=primary]...[/c]` ou `[c=#RRGGBB]...[/c]`; os argumentos não conseguem injetar cores.

## 3D2D, câmera, efeitos (cliente)

```lua
PLib.World3D.Label("crate_" .. ent:EntIndex(), { ent = ent, text = "Crate", offset = Vector(0, 0, 40) })
PLib.World3D.Marker("objective", { pos = pos, label = "Objective", arrow = true })
PLib.Camera.Orbit(ent, { duration = 6 })
PLib.Effects.Vignette(Color(255, 0, 0), 1)
```

## Entidades e jogadores

`PLib.Entities.Spawn(class, { pos, ang, model, owner, tag, limit, lifetime, freeze })` cria com dono, limite por dono, tempo de vida e entrada de undo. `PLib.Players.Cooldown(ply, "use_crate", 30)` devolve `false` enquanto o tempo de espera corre; `PLib.Players.IsAFK(ply)` segue `p_lib.afkSeconds`.
