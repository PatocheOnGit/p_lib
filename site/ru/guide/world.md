---
description: "Инструменты геймплея Garry's Mod в p_lib: трассировки, зоны, состояние игрока с видимостью (замена NWVars), переназначаемые клавиши, удержание для взаимодействия, синхронные часы, 3D2D, камера."
---

# Мир и геймплей

Добавьте `"world"` в `uses`.

## Трассировки и пространственные запросы

```lua
local tr = PLib.Trace.Eye(ply, 256)                             -- на что смотрит игрок
local spot = PLib.Trace.FindFreeSpot(ply:GetPos(), { filter = ply, radius = 128 })
local near = PLib.Spatial.PlayersInRadius(pos, 300)
local seen = PLib.Spatial.PlayersInCone(ply:EyePos(), ply:GetAimVector(), 30, 1000)
```

Результаты `Trace.Line` и `Trace.Hull` являются переиспользуемыми таблицами: копируйте то, что хотите сохранить.

## Зоны

```lua
PLib.Zones.Define("spawn", { type = "box", min = Vector(-200, -200, 0), max = Vector(200, 200, 200) })
PLib.Zones.Define("fountain", { type = "sphere", center = Vector(0, 0, 0), radius = 150 })
PLib.Zones.Define("park", { type = "prism", points = { 0, 0, 500, 0, 500, 500 }, zMin = 0, zMax = 300 })

PLib.Zones.On("enter", "my_addon", function(ply, zone) A.Notify(ply, "zone.enter", { zone = zone.id }) end)
PLib.Zones.On("leave", "my_addon", function(ply, zone) end)
```

Игроки проверяются по несколько за раз (`p_lib.zoneInterval`); пока нет ни одной зоны, ничего не выполняется.

## Состояние игрока с видимостью

Замена NWVars: значения отправляются только тем игрокам, которым их можно видеть.

```lua
PLib.State.Define("my_addon.level", { type = "int", default = 1, visibility = "all" })
PLib.State.Define("my_addon.money", { type = "int", default = 0, visibility = "self" })
PLib.State.Define("my_addon.report", { type = "string", maxLength = 64, default = "", visibility = "privilege", privilege = "my_addon.staff" })
PLib.State.Define("my_addon.emote", { type = "string", maxLength = 24, default = "", visibility = "nearby", radius = 400 })

PLib.State.Set(ply, "my_addon.level", 5)          -- сервер
PLib.State.Get(ply, "my_addon.level")             -- оба реалма
hook.Add("PLib.State.OnChanged", "my_addon", function(ply, key, value, before) end)
```

| Видимость | Кто получает |
|---|---|
| `self` | только сам игрок |
| `all` | все |
| `privilege` | игроки с привилегией (владелец получает значение, только если у него есть привилегия) |
| `nearby` | владелец и игроки в пределах `radius`; стирается, когда они уходят |
| `none` | никто: только сервер |

## Ввод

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

Игроки переназначают клавишу в меню; сервер читает её через userinfo. Удержание отменяется, если игрок отходит, отворачивается или получает урон.

## Часы, чат, аудио

```lua
PLib.Clock.StartCountdown("round", 300, nil, "my_addon", "round.time_left")   -- синхронно у всех клиентов
PLib.Clock.Daily("restart_warning", "05:55", function() end)
PLib.Chat.Send(ply, "my_addon", "chat.welcome", { name = ply:Nick() })         -- "[c=primary]{name}[/c] joined"
PLib.Audio.PlayFor(ply, "buttons/blip1.wav")
```

Фразы чата используют метки `[c=primary]...[/c]` или `[c=#RRGGBB]...[/c]`; аргументы не могут внедрять цвета.

## 3D2D, камера, эффекты (клиент)

```lua
PLib.World3D.Label("crate_" .. ent:EntIndex(), { ent = ent, text = "Crate", offset = Vector(0, 0, 40) })
PLib.World3D.Marker("objective", { pos = pos, label = "Objective", arrow = true })
PLib.Camera.Orbit(ent, { duration = 6 })
PLib.Effects.Vignette(Color(255, 0, 0), 1)
```

## Сущности и игроки

`PLib.Entities.Spawn(class, { pos, ang, model, owner, tag, limit, lifetime, freeze })` создаёт сущность с владельцем, лимитом на владельца, временем жизни и записью в undo. `PLib.Players.Cooldown(ply, "use_crate", 30)` возвращает `false`, пока идёт перезарядка; `PLib.Players.IsAFK(ply)` следует `p_lib.afkSeconds`.
