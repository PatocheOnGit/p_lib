---
description: "Хранилище базы данных для аддонов Garry's Mod с p_lib: объявленные таблицы, SQLite или MySQLOO, безопасные запросы, данные ключ-значение на игрока, атомарные JSON-файлы."
---

# Хранилище и данные

## Объявленные таблицы

Таблицы объявляются один раз; p_lib создаёт их, добавляет недостающие столбцы и строит каждый запрос с параметрами. SQL вы не пишете никогда.

```lua
-- сервер
A.Storage.Define("orders", {
    columns = {
        { "id", "integer", primary = true, auto = true },
        { "steamid", "text", notNull = true, size = 20 },
        { "item", "text", size = 32 },
        { "total", "integer", default = 0 },
        { "note", "text", long = true },
    },
    indexes = { { "steamid" } },
})

A.Storage.Insert("orders", { steamid = ply:SteamID64(), item = "apple", total = 10 }, function(id) end)
A.Storage.Select("orders", { where = { steamid = sid, total = { ">=", 100 } }, order = { "id", "desc" }, limit = 20 }, function(rows) end)
A.Storage.First("orders", { id = 4 }, function(row) end)
A.Storage.Count("orders", { item = { "in", { "apple", "pear" } } }, function(n) end)
A.Storage.Update("orders", { id = 4 }, { total = 15 }, function(changed) end)
A.Storage.Upsert("orders", { id = 4, steamid = sid, total = 20 }, { "id" })
A.Storage.Delete("orders", { id = 4 })
```

- Типы столбцов: `integer`, `text`, `real`; параметры `primary` (несколько столбцов дают составной ключ), `auto`, `notNull`, `default`, `size`, `long`.
- Условия: значение означает `=`, либо `{ op, value }` с `= != < <= > >= in contains` (`contains` экранирует `%` и `_`), и `["$or"] = { { a = 1 }, { b = 2 } }`.
- `Update` и `Delete` без условия отклоняются; `limit` ограничен 1000.
- Обратные вызовы получают `(result, error)`.
- `A.Storage.Batch(fn)` объединяет записи SQLite внутри `fn` в одну транзакцию: одна синхронизация с диском вместо одной на запись, для импорта и массовых сохранений.
- Драйверы: SQLite (по умолчанию), MySQL через MySQLOO (`data/p_lib/database.json`), память (тесты).

## Данные ключ-значение (пак `data`) {#key-value-data-data-pack}

Для счётчиков, небольших состояний или значений на игрока таблица не нужна:

```lua
-- uses = { "data" }
A.Data.Set("jackpot", 500)
A.Data.Get("jackpot", 0):Then(function(n) end)
A.Data.Increment("visits")
A.Data.Update("record", function(old) return math.max(old, score) end, 0)

local p = A.Data.Player(ply)                 -- или SteamID64
p.Increment("kills")
p.All():Then(function(values) PrintTable(values) end)
```

Каждый вызов возвращает промис. Операции с одним ключом выполняются одна за другой, поэтому одновременные увеличения никогда не теряют запись. Значением может быть любое JSON-совместимое значение до 64 КБ.

## JSON-файлы

```lua
local path = A.Data.File("state")                 -- p_lib/addons/my_addon/state.json
PLib.Files.WriteJSON(path, { round = 4 }, true)    -- с отступами
local value, source = PLib.Files.ReadJSON(path, {}) -- source: "main", "backup" или "missing"
```

`WriteJSON` пишет временный файл, читает его обратно, сохраняет прошлую версию как `.bak.json` и затем переименовывает. `ReadJSON` берёт резервную копию, если основной файл отсутствует или повреждён. Пути проверяются (без `..`, только `.json`).

## Экспорт настроек

`p_lib config_export my_addon` записывает изменённые настройки аддона в `data/p_lib/exports/my_addon.json`; `p_lib config_import my_addon` применяет их обратно, каждое значение проходит через свою схему.
