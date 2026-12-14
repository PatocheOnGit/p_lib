---
description: "Stockage en base de données pour les addons Garry's Mod avec p_lib : tables déclarées, SQLite ou MySQLOO, requêtes sûres, données clé-valeur par joueur, fichiers JSON atomiques."
---

# Stockage et données

## Tables déclarées

Les tables sont déclarées une fois ; p_lib les crée, ajoute les colonnes manquantes et construit chaque requête avec des paramètres. Vous n'écrivez jamais de SQL.

```lua
-- serveur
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

- Types de colonnes : `integer`, `text`, `real` ; options `primary` (plusieurs colonnes forment une clé composite), `auto`, `notNull`, `default`, `size`, `long`.
- Conditions : une valeur signifie `=`, ou `{ op, value }` avec `= != < <= > >= in contains` (`contains` échappe `%` et `_`), et `["$or"] = { { a = 1 }, { b = 2 } }`.
- `Update` et `Delete` sans condition sont refusés ; `limit` est plafonné à 1000.
- Les callbacks reçoivent `(result, error)`.
- `A.Storage.Batch(fn)` regroupe les écritures SQLite faites dans `fn` en une transaction : une seule écriture disque au lieu d'une par requête, pour les imports et les sauvegardes en masse.
- Pilotes : SQLite (par défaut), MySQL via MySQLOO (`data/p_lib/database.json`), mémoire (tests).

## Données clé-valeur (pack `data`) {#key-value-data-data-pack}

Pour des compteurs, de petits états ou des valeurs par joueur, pas besoin de table :

```lua
-- uses = { "data" }
A.Data.Set("jackpot", 500)
A.Data.Get("jackpot", 0):Then(function(n) end)
A.Data.Increment("visits")
A.Data.Update("record", function(old) return math.max(old, score) end, 0)

local p = A.Data.Player(ply)                 -- ou un SteamID64
p.Increment("kills")
p.All():Then(function(values) PrintTable(values) end)
```

Chaque appel renvoie une promesse. Les opérations sur une même clé s'exécutent l'une après l'autre : des incréments simultanés ne perdent jamais d'écriture. Les valeurs peuvent être n'importe quelle valeur compatible JSON jusqu'à 64 Ko.

## Fichiers JSON

```lua
local path = A.Data.File("state")                 -- p_lib/addons/my_addon/state.json
PLib.Files.WriteJSON(path, { round = 4 }, true)    -- indenté
local value, source = PLib.Files.ReadJSON(path, {}) -- source : "main", "backup" ou "missing"
```

`WriteJSON` écrit un fichier temporaire, le relit, garde la version précédente en `.bak.json`, puis renomme. `ReadJSON` se rabat sur la sauvegarde si le fichier principal manque ou est cassé. Les chemins sont validés (pas de `..`, `.json` uniquement).

## Exporter les réglages

`p_lib config_export my_addon` écrit les réglages modifiés d'un addon dans `data/p_lib/exports/my_addon.json` ; `p_lib config_import my_addon` les réapplique, chaque valeur passant par son schéma.
