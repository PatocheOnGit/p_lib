---
description: "Команды консоли и чата для аддонов Garry's Mod с p_lib: типизированные аргументы, поиск игрока, длительности, привилегии, переведённая справка."
---

# Команды

Каждый аддон получает одну консольную команду (`command` из манифеста, по умолчанию id) с подкомандами, типизированными аргументами, привилегиями и переведённой справкой.

```lua
A.Commands.Add("give", {
    privilege = "admin",                  -- my_addon.admin
    help = "commands.give",               -- ключ фразы аддона
    chat = { "give" },                    -- также !give / /give в чате
    args = {
        { "target", "player" },
        { "amount", "int", min = 1, max = 1000 },
        { "reason", "rest", max = 120, optional = true, default = "" },
    },
    run = function(ctx, args)
        giveMoney(args.target, args.amount)
        ctx:Reply("given", { name = args.target:Nick(), n = args.amount }, PLib.NOTIFY_SUCCESS)
    end,
})
```

```
my_addon give Bob 50 for the event
my_addon help
```

## Типы аргументов

| Тип | Принимает | Параметры |
|---|---|---|
| `player` | часть имени, SteamID, SteamID64, `#userid`, `^` или `@me` (вы сами) ; неоднозначные имена отклоняются | |
| `steamid` | SteamID или SteamID64 | |
| `int`, `number` | число | `min`, `max` |
| `string` | одно слово (или в кавычках), очищенное | `max` |
| `rest` | остаток строки | `max` |
| `duration` | `30m`, `2h`, `1d`, `1h30m`, `perm` | `unit` (единица для числа без суффикса) |
| `bool` | `on/off`, `true/false`, `1/0`, `yes/no`, `oui/non` | |
| `enum` | одно из `values` | `values` |

Любой аргумент может быть `optional = true` с `default`.

## Контекст

`run(ctx, args)` получает:

- `ctx.actor`: игрока или `PLib.Console`;
- `ctx:Reply(key, args, kind)`: переведённый ответ (уведомление для игроков, строка в консоли для сервера);
- `ctx:Print(text)`: сырая строка в консоль автора.

## Реалмы

По умолчанию команды выполняются на сервере: если ввести их на клиенте, строка пересылается на сервер и проверяется там. `realm = "client"` выполняется локально на клиенте (например, чтобы открыть окно); `realm = "shared"` выполняется там, где введена.

## Чат

`chat = { "word" }` добавляет `!word` и `/word` (префиксы в `p_lib.chatPrefixes`). `A.Commands.ChatAlias("shop")` заставляет `!shop <sub> ...` запускать команду аддона. Команды в чате можно выключить через `p_lib.chatCommands`.
