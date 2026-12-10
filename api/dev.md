---
url: https://patocheongit.github.io/p_lib/api/dev.md
description: >-
  p_lib test and benchmark API for Garry's Mod: test suites, assertions, async
  tests, server and client runs, micro benchmarks.
---

# Tests and benchmarks

Loaded with `uses = { "dev" }`.

## PLib.Test

| API | |
|---|---|
| `Suite(ns, name, opts, fn(t))` | `opts`: `realm` (`server`, `client`, `shared` by default), `timeout` (seconds, default 15) ; `opts` may be omitted |
| `RunServer(filter)`, `RunClient(filter)` → promise of a summary | `filter`: text found in `ns/name`, or `all` |
| `Run(filter, onSuite)`, `Select(filter)` | |

Summary: `{ passed, failed, suites, failures = { "ns/name: label" } }`.

| `t` method | |
|---|---|
| `Check(label, condition, detail)` | |
| `Equal(label, got, expected)` | deep |
| `Near(label, got, expected, epsilon)` | |
| `Throws(label, fn, pattern)` | |
| `Await(promise)`, `Wait(seconds)` | suites run in a coroutine |
| `Log(fmt, ...)` | note printed with the result |

Command: `p_lib test <filter> [server|client|all]` (privilege `p_lib.dev`).

## PLib.Bench

`Measure(fn, iterations = 1000, batches = 5)` → `{ iterations, us (median microseconds per call), best }` ; `Report(name, data)` prints `[p_lib bench] name {json}` on the client and the server console.
