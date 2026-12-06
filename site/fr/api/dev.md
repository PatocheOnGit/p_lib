---
description: "API de tests et de benchmarks de p_lib pour Garry's Mod : suites de tests, assertions, tests asynchrones, exécution serveur et client, micro-benchmarks."
---

# Tests et benchmarks

Chargés avec `uses = { "dev" }`.

## PLib.Test

| API | |
|---|---|
| `Suite(ns, name, opts, fn(t))` | `opts` : `realm` (`server`, `client`, `shared` par défaut), `timeout` (secondes, 15 par défaut) ; `opts` peut être omis |
| `RunServer(filter)`, `RunClient(filter)` → promesse d'un résumé | `filter` : texte présent dans `ns/name`, ou `all` |
| `Run(filter, onSuite)`, `Select(filter)` | |

Résumé : `{ passed, failed, suites, failures = { "ns/name: label" } }`.

| Méthode de `t` | |
|---|---|
| `Check(label, condition, detail)` | |
| `Equal(label, got, expected)` | profonde |
| `Near(label, got, expected, epsilon)` | |
| `Throws(label, fn, pattern)` | |
| `Await(promise)`, `Wait(seconds)` | les suites tournent dans une coroutine |
| `Log(fmt, ...)` | note affichée avec le résultat |

Commande : `p_lib test <filtre> [server|client|all]` (privilège `p_lib.dev`).

## PLib.Bench

`Measure(fn, iterations = 1000, batches = 5)` → `{ iterations, us (médiane en microsecondes par appel), best }` ; `Report(name, data)` affiche `[p_lib bench] name {json}` dans la console du client et du serveur.
