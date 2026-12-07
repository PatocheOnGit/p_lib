---
description: "Tester des addons Garry's Mod avec p_lib : suites de tests en jeu, simulateur GMod hors jeu pour LuaJIT, benchmarks et vérification statique du Lua."
---

# Tests

Ajoutez `"dev"` à `uses` et mettez vos suites dans un dossier `tests/` listé dans `files`.

```lua
-- lua/my_addon/tests/sh_prices.lua
local A = PLib.Get("my_addon")

PLib.Test.Suite("my_addon", "prices", function(t)
    t:Equal("two apples", price("apple", 2), 10)
    t:Near("discount", applyDiscount(10, 0.15), 8.5)
    t:Throws("unknown item", function() price("nothing", 1) end, "unknown item")
end)

PLib.Test.Suite("my_addon", "server.storage", { realm = "server", timeout = 10 }, function(t)
    local id = t:Await(PLib.Async.Promise(function(resolve)
        A.Storage.Insert("orders", { steamid = "76561198000000001", total = 5 }, resolve)
    end))
    t:Check("inserted", type(id) == "number", id)
end)
```

| Méthode | Vérifie |
|---|---|
| `t:Check(label, condition, detail)` | une condition ; `detail` est affiché en cas d'échec |
| `t:Equal(label, got, expected)` | égalité profonde |
| `t:Near(label, got, expected, epsilon)` | nombres |
| `t:Throws(label, fn, pattern)` | `fn` lève une erreur (correspondant à `pattern`) |
| `t:Await(promise)` | attend une promesse dans la suite |
| `t:Wait(seconds)`, `t:Log(fmt, ...)` | |

Les suites sans `realm` s'exécutent des deux côtés. Lancez-les en jeu avec `p_lib test my_addon [server|client|all]` (privilège `p_lib.dev`) ; les résultats s'affichent aussi dans la console du serveur.

## Hors jeu

Le dépôt de p_lib contient un simulateur de Garry's Mod (`tests/mocks/`) : realms, net, timers, hooks, joueurs, entités, fichiers, panneaux. `luajit tests/run.lua` démarre p_lib et le Lab dedans et exécute chaque suite sur un serveur et sur des clients, plus des specs écrites directement contre le simulateur (`tests/spec/*.lua`). 

Pour votre propre addon, écrivez des specs dans `tests/spec/*_spec.lua` et lancez-les depuis le dossier de l'addon, avec p_lib à côté :

```
luajit ../p_lib/tests/run.lua --addon .
```

```lua
-- my_addon/tests/spec/shop_spec.lua
local helpers = require("helpers")

describe("shop", function()
    it("sells an apple", function()
        local w, PLib = helpers.world()               -- p_lib et votre addon, serveur et clients
        local ply = w:AddPlayer({ name = "Alice" })
        w:Advance(1)
        expect(PLib.Get("my_addon") ~= nil):toBe(true)
        helpers.noFailures(w)                          -- erreurs Lua, erreurs attrapées par p_lib, addons qui n'ont pas chargé
    end)
end)
```

## Benchmarks

```lua
local result = PLib.Bench.Measure(function() expensive() end, 1000)   -- 5 lots de 1000 appels
PLib.Bench.Report("my_addon.expensive", result)                       -- { iterations, us = médiane en microsecondes par appel, best }
```

## Vérification statique

`luajit tools/check.lua` vérifie chaque fichier Lua du dépôt : syntaxe, aucune globale écrite sauf `PLib`, API interdites (`RunString`, `CompileString`, `SendLua`, `BroadcastLua`, `net.ReadTable`, `net.ReadType`, `SetAllowLua(true)`, variables NW2...), ni BOM, ni CRLF, ni caractères de contrôle.

Pour votre addon : `luajit ../p_lib/tools/check.lua --root lua`. Ajoutez `--global MyAddon` s'il écrit sa propre globale, et `--allow http.Fetch=cl_file.lua` pour une exception voulue dans un fichier.
