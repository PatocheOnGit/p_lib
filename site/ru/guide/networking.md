---
description: "Защищённая сеть в Garry's Mod с p_lib: типизированные и ограниченные net-сообщения, лимиты частоты, привилегии, клиентские запросы с промисами, большие сжатые потоки."
---

# Сеть

Весь сетевой трафик идёт через объявленные сообщения. У сообщения есть направление, фиксированный список типизированных полей с ограничениями, необязательный лимит частоты и необязательная привилегия. Всё, что не подходит, отбрасывается **до** вашего обработчика и засчитывается отправителю.

## Сообщения

```lua
-- общий файл
A.Net.Register("buy", {
    dir = "toServer",
    privilege = "use",
    rate = { 3, 1 },                                   -- 3 сразу, затем 1 в секунду
    fields = {
        { "item", "str", 32 },                         -- строка, не больше 32 символов
        { "qty", "u8", { min = 1, max = 10 } },
    },
})

A.Net.Register("receipt", {
    dir = "toClient",
    fields = { { "total", "u32" }, { "items", "list", { of = "u16", max = 32 } } },
})
```

```lua
-- сервер
A.Net.Receive("buy", function(ply, data)
    -- data.item и data.qty уже проверены
    A.Net.Send("receipt", { total = 120, items = { 1, 4 } }, ply)
end)

-- клиент
A.Net.Receive("receipt", function(data) ... end)
A.Net.SendToServer("buy", { item = "apple", qty = 2 })
```

### Кодеки {#codecs}

| Кодек | Значение | Параметры |
|---|---|---|
| `u8 u16 u32` | беззнаковое целое | `min`, `max` |
| `i8 i16 i32` | знаковое целое | `min`, `max` |
| `bool` | логическое | |
| `float`, `double` | число | |
| `vec`, `ang` | Vector, Angle | |
| `ent` | сущность | |
| `player` | игрок, передаётся как индекс сущности на минимальном числе бит для количества слотов ; всё остальное отклоняется | `optional` (допускает никого: `NULL`) |
| `color` | Color | |
| `str` | строка UTF-8, очищенная | максимальная длина (обязательно), `pattern`, `raw` |
| `steamid` | SteamID64 | |
| `data` | двоичная строка | максимум байт |
| `list` | список | `of` (кодек), `max` (обязательно) |
| `json` | любая таблица | **только от сервера к клиенту** |

Клиенты никогда не могут отправить `json`: всё, что они отправляют, имеет фиксированную форму и размер. `net.ReadTable` и `net.ReadType` не используются никогда.

## Запросы

Клиент спрашивает, сервер отвечает, клиент получает обратный вызов или промис.

```lua
A.Net.RegisterRequest("balance", { privilege = "use", rate = { 5, 2 }, reply = { { "money", "i32" } } })

-- сервер
A.Net.Answer("balance", function(ply, data)
    if not ready(ply) then return false, "my_addon.errors.not_ready" end    -- отказ с ключом фразы
    return true, { money = getMoney(ply) }
end)

-- клиент
A.Net.RequestAsync("balance"):Then(function(reply) print(reply.money) end, function(err) print(A.L(err)) end)
A.Net.Request("balance", {}, function(ok, result) end, 5)                   -- форма с обратным вызовом, тайм-аут 5 с
```

Игрок без привилегии сразу получает ошибку `denied`, игрок, который спрашивает слишком часто, получает `rate`; `timeout` означает, что сервер не ответил вовремя.

## Потоки

Данные больше одного net-сообщения (64 КБ) разбиваются, сжимаются и собираются обратно, с квотой на игрока.

```lua
A.Net.RegisterStream("logs", { dir = "toClient", maxBytes = 1024 * 1024 })
A.Net.Stream("logs", util.TableToJSON(rows), ply, function() print("sent") end)
A.Net.ReceiveStream("logs", function(payload) ... end)

A.Net.RegisterStream("upload", { dir = "toServer", maxBytes = 256 * 1024, privilege = "use", json = true })
```

## Наблюдение за трафиком

`p_lib netstats` показывает отправленные, полученные и отклонённые сообщения; `PLib.Net.AbuseCount(ply)` даёт число отклонённых сообщений игрока, а хук `PLib.Net.OnRejected` позволяет на это реагировать.
