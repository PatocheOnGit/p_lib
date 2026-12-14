---
url: https://patocheongit.github.io/p_lib/guide/storage.md
description: >-
  Database storage for Garry's Mod addons with p_lib: declared tables, SQLite or
  MySQLOO, safe queries, key-value data per player, atomic JSON files.
---

# Storage and data

## Declared tables

Tables are declared once; p_lib creates them, adds missing columns, and builds every query with parameters. You never write SQL.

```lua
-- server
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

* Column types: `integer`, `text`, `real`; options `primary` (several columns make a composite key), `auto`, `notNull`, `default`, `size`, `long`.
* Conditions: a value means `=`, or `{ op, value }` with `= != < <= > >= in contains` (`contains` escapes `%` and `_`), and `["$or"] = { { a = 1 }, { b = 2 } }`.
* `Update` and `Delete` without a condition are refused; `limit` is capped at 1000.
* Callbacks receive `(result, error)`.
* `A.Storage.Batch(fn)` groups the SQLite writes made inside `fn` in one transaction: one disk sync instead of one per write, for imports and bulk saves.
* Drivers: SQLite (default), MySQL through MySQLOO (`data/p_lib/database.json`), memory (tests).

## Key-value data (`data` pack)

For counters, small states or per-player values, no table is needed:

```lua
-- uses = { "data" }
A.Data.Set("jackpot", 500)
A.Data.Get("jackpot", 0):Then(function(n) end)
A.Data.Increment("visits")
A.Data.Update("record", function(old) return math.max(old, score) end, 0)

local p = A.Data.Player(ply)                 -- or a SteamID64
p.Increment("kills")
p.All():Then(function(values) PrintTable(values) end)
```

Every call returns a promise. Operations on the same key run one after the other, so concurrent increments never lose a write. Values are any JSON-compatible value up to 64 KB.

## JSON files

```lua
local path = A.Data.File("state")                 -- p_lib/addons/my_addon/state.json
PLib.Files.WriteJSON(path, { round = 4 }, true)    -- pretty printed
local value, source = PLib.Files.ReadJSON(path, {}) -- source: "main", "backup" or "missing"
```

`WriteJSON` writes a temporary file, reads it back, keeps the previous version as `.bak.json`, then renames. `ReadJSON` falls back to the backup if the main file is missing or broken. Paths are validated (no `..`, `.json` only).

## Exporting settings

`p_lib config_export my_addon` writes the changed settings of an addon to `data/p_lib/exports/my_addon.json`; `p_lib config_import my_addon` applies them back, each value going through its schema.
