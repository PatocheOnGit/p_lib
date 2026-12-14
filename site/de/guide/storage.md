---
description: "Datenbankspeicher für Garry's-Mod-Addons mit p_lib: deklarierte Tabellen, SQLite oder MySQLOO, sichere Abfragen, Schlüssel-Wert-Daten pro Spieler, atomare JSON-Dateien."
---

# Speicher und Daten

## Deklarierte Tabellen

Tabellen werden einmal deklariert; p_lib legt sie an, ergänzt fehlende Spalten und baut jede Abfrage mit Parametern. Sie schreiben nie SQL.

```lua
-- Server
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

- Spaltentypen: `integer`, `text`, `real`; Optionen `primary` (mehrere Spalten ergeben einen zusammengesetzten Schlüssel), `auto`, `notNull`, `default`, `size`, `long`.
- Bedingungen: ein Wert bedeutet `=`, oder `{ op, value }` mit `= != < <= > >= in contains` (`contains` maskiert `%` und `_`), sowie `["$or"] = { { a = 1 }, { b = 2 } }`.
- `Update` und `Delete` ohne Bedingung werden abgelehnt; `limit` ist auf 1000 begrenzt.
- Callbacks erhalten `(result, error)`.
- `A.Storage.Batch(fn)` fasst die SQLite-Schreibvorgänge in `fn` zu einer Transaktion zusammen: ein Festplatten-Sync statt einem pro Schreibvorgang, für Importe und Massenspeicherungen.
- Treiber: SQLite (Standard), MySQL über MySQLOO (`data/p_lib/database.json`), Speicher (Tests).

## Schlüssel-Wert-Daten (Pack `data`) {#key-value-data-data-pack}

Für Zähler, kleine Zustände oder Werte pro Spieler braucht es keine Tabelle:

```lua
-- uses = { "data" }
A.Data.Set("jackpot", 500)
A.Data.Get("jackpot", 0):Then(function(n) end)
A.Data.Increment("visits")
A.Data.Update("record", function(old) return math.max(old, score) end, 0)

local p = A.Data.Player(ply)                 -- oder eine SteamID64
p.Increment("kills")
p.All():Then(function(values) PrintTable(values) end)
```

Jeder Aufruf gibt ein Promise zurück. Operationen auf demselben Schlüssel laufen nacheinander, sodass gleichzeitige Erhöhungen nie einen Schreibvorgang verlieren. Werte sind beliebige JSON-kompatible Werte bis 64 KB.

## JSON-Dateien

```lua
local path = A.Data.File("state")                 -- p_lib/addons/my_addon/state.json
PLib.Files.WriteJSON(path, { round = 4 }, true)    -- formatiert
local value, source = PLib.Files.ReadJSON(path, {}) -- source: "main", "backup" oder "missing"
```

`WriteJSON` schreibt eine temporäre Datei, liest sie zurück, behält die vorherige Version als `.bak.json` und benennt dann um. `ReadJSON` greift auf die Sicherung zurück, wenn die Hauptdatei fehlt oder beschädigt ist. Pfade werden geprüft (kein `..`, nur `.json`).

## Einstellungen exportieren

`p_lib config_export my_addon` schreibt die geänderten Einstellungen eines Addons nach `data/p_lib/exports/my_addon.json`; `p_lib config_import my_addon` wendet sie wieder an, wobei jeder Wert durch sein Schema läuft.
