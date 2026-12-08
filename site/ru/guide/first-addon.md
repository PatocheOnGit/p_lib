---
description: "Пошаговый урок: ваш первый аддон Garry's Mod на p_lib: манифест, переводы, настройка, консольная команда, сетевой запрос и окно."
---

# Ваш первый аддон

Мы делаем `greeter`: настройку, переведённое сообщение, консольную команду, сетевой запрос и маленькое окно. Около 60 строк.

## 1. Файлы

```
greeter/
├─ addon.json
├─ lua/p_lib_addons/greeter.lua
└─ lua/greeter/
   ├─ lang/en.lua
   ├─ lang/ru.lua
   ├─ sh_greeter.lua
   ├─ sv_greeter.lua
   └─ cl_greeter.lua
```

Префикс файла определяет, где он выполняется: `sv_` на сервере, `cl_` на клиентах (p_lib сам их отправляет), `sh_` и там, и там. Файлы языков загружаются автоматически.

## 2. Манифест

```lua
-- lua/p_lib_addons/greeter.lua
return {
    id = "greeter",
    name = "Greeter",
    version = "1.0.0",
    prefix = "greet",                -- сетевые сообщения greet.*, convars greet_*, таблицы greet_*
    requires = { p_lib = "^1.0" },
    uses = { "ui" },                 -- нам нужен нативный набор интерфейса
    root = "greeter/",
    files = { "sh_greeter.lua", "sv_greeter.lua", "cl_greeter.lua" },
}
```

## 3. Переводы

```lua
-- lua/greeter/lang/en.lua
return {
    welcome = "Welcome {name}, {n} players are online",
    stats = { one = "You have been greeted {n} time", other = "You have been greeted {n} times" },
    title = "Greeter",
    config = { message = "Show the welcome message" },
    commands = { stats = "Show how many times you were greeted" },
}
```

```lua
-- lua/greeter/lang/ru.lua
return {
    welcome = "Добро пожаловать, {name}, сейчас в сети игроков: {n}",
    stats = { one = "Вас приветствовали {n} раз", few = "Вас приветствовали {n} раза", many = "Вас приветствовали {n} раз", other = "Вас приветствовали {n} раза" },
    title = "Приветствие",
    config = { message = "Показывать приветствие" },
    commands = { stats = "Сколько раз вас приветствовали" },
}
```

## 4. Общий код

```lua
-- lua/greeter/sh_greeter.lua
local A = PLib.Get("greeter")

A.Config.Define("message", { category = "general", type = "bool", default = true, replicated = true })
A.Perm.Register("use", "user", "Use the greeter")

A.Net.RegisterRequest("stats", {
    privilege = "use",
    rate = { 3, 1 },
    reply = { { "count", "u16" } },
})
```

## 5. Сервер

```lua
-- lua/greeter/sv_greeter.lua
local A = PLib.Get("greeter")

A.Storage.Define("visits", {
    columns = { { "steamid", "text", primary = true, size = 20 }, { "count", "integer", default = 0 } },
})

local counts = {}

A.OnPlayerReady(function(ply)
    local sid = ply:SteamID64()
    A.Storage.First("visits", { steamid = sid }, function(row)
        counts[sid] = (row and row.count or 0) + 1
        A.Storage.Upsert("visits", { steamid = sid, count = counts[sid] }, { "steamid" })
        if A.Config.Get("message") then
            A.Notify(ply, "welcome", { name = ply:Nick(), n = player.GetCount() }, PLib.NOTIFY_SUCCESS)
        end
    end)
end)

A.Net.Answer("stats", function(ply)
    return true, { count = counts[ply:SteamID64()] or 0 }
end)
```

Игрок получает только ключ и аргументы; текст переводится на его стороне, на его языке.

## 6. Клиент

```lua
-- lua/greeter/cl_greeter.lua
local A = PLib.Get("greeter")
local UI = PLib.UI

local function open(count)
    local frame = UI.Frame(A.L("title"), { w = 0.25, h = 0.2, minW = 320, minH = 160 })
    UI.Label(frame:GetBody(), A.L("stats", { n = count }), "lg"):Dock(TOP)
    frame:Open()
end

A.Commands.Add("stats", {
    realm = "client",
    privilege = "use",
    help = "commands.stats",
    run = function()
        A.Net.RequestAsync("stats"):Then(function(reply) open(reply.count) end)
    end,
})
```

Введите `greeter stats` в консоли. Запрос ограничен по частоте и проверяется на привилегию `greeter.use` до того, как дойдёт до `Answer`.

## 7. Что вы получили бесплатно

- `greeter.message` появляется в меню настроек (`p_lib menu`) у суперадминов, с переведённым названием.
- `greeter help` выводит команды с переведённой справкой.
- Игрок, который спамит `greet.stats`, отсекается и учитывается (`p_lib netstats`).
- Если p_lib нет или он слишком старый, аддон не загружается, а причина выводится в консоль.

## 8. Автодополнение в VS Code

С расширением Lua Language Server (`sumneko.lua`) добавьте определения p_lib в `.luarc.json` вашего аддона:

```json
{ "workspace.library": ["путь/к/p_lib/luals/library"] }
```

Папка `luals` лежит в [репозитории](https://github.com/PatocheOnGit/p_lib/tree/main/luals). Вы получите автодополнение, документацию и проверку типов для `PLib.*` и контекста `A.*`: `A.Confg` или `A.Config.Define(42, ...)` подчёркиваются.

Дальше читайте [Основные понятия](./concepts) или [Lab](https://github.com/PatocheOnGit/p_lib/tree/main/p_lib_lab) как пример полного аддона.
