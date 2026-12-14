---
description: "Armazenamento em banco de dados para addons de Garry's Mod com o p_lib: tabelas declaradas, SQLite ou MySQLOO, consultas seguras, dados chave-valor por jogador, arquivos JSON atômicos."
---

# Armazenamento e dados

## Tabelas declaradas

As tabelas são declaradas uma vez; o p_lib as cria, adiciona as colunas que faltam e monta cada consulta com parâmetros. Você nunca escreve SQL.

```lua
-- servidor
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

- Tipos de coluna: `integer`, `text`, `real`; opções `primary` (várias colunas formam uma chave composta), `auto`, `notNull`, `default`, `size`, `long`.
- Condições: um valor significa `=`, ou `{ op, value }` com `= != < <= > >= in contains` (`contains` escapa `%` e `_`), e `["$or"] = { { a = 1 }, { b = 2 } }`.
- `Update` e `Delete` sem condição são recusados; `limit` tem teto de 1000.
- Os callbacks recebem `(result, error)`.
- `A.Storage.Batch(fn)` agrupa as escritas SQLite feitas dentro de `fn` em uma transação: uma sincronização com o disco em vez de uma por escrita, para importações e salvamentos em massa.
- Drivers: SQLite (padrão), MySQL via MySQLOO (`data/p_lib/database.json`), memória (testes).

## Dados chave-valor (pack `data`) {#key-value-data-data-pack}

Para contadores, pequenos estados ou valores por jogador, não precisa de tabela:

```lua
-- uses = { "data" }
A.Data.Set("jackpot", 500)
A.Data.Get("jackpot", 0):Then(function(n) end)
A.Data.Increment("visits")
A.Data.Update("record", function(old) return math.max(old, score) end, 0)

local p = A.Data.Player(ply)                 -- ou um SteamID64
p.Increment("kills")
p.All():Then(function(values) PrintTable(values) end)
```

Toda chamada devolve uma promise. Operações na mesma chave rodam uma depois da outra, então incrementos simultâneos nunca perdem uma escrita. Os valores podem ser qualquer valor compatível com JSON de até 64 KB.

## Arquivos JSON

```lua
local path = A.Data.File("state")                 -- p_lib/addons/my_addon/state.json
PLib.Files.WriteJSON(path, { round = 4 }, true)    -- formatado
local value, source = PLib.Files.ReadJSON(path, {}) -- source: "main", "backup" ou "missing"
```

`WriteJSON` escreve um arquivo temporário, relê o conteúdo, guarda a versão anterior como `.bak.json` e depois renomeia. `ReadJSON` usa o backup se o arquivo principal faltar ou estiver corrompido. Os caminhos são validados (sem `..`, só `.json`).

## Exportando configurações

`p_lib config_export my_addon` grava as configurações alteradas de um addon em `data/p_lib/exports/my_addon.json`; `p_lib config_import my_addon` as aplica de volta, cada valor passando pelo seu schema.
