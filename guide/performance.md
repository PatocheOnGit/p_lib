---
url: https://patocheongit.github.io/p_lib/guide/performance.md
description: >-
  Performance of p_lib in Garry's Mod: no idle hooks, allocation-free helpers,
  batched networking, virtualized lists, release builds loading in 65 ms.
---

# Performance

## What p_lib does

* **No hook while idle.** Zones, animations, toasts, screens, nearby state and web updates add their `Think` or paint hooks only while they have work, and remove them after.
* **Allocation-free helpers** for hot paths: `PLib.Vec` operates in place, `UI.Shapes` reuses its buffers, `PLib.DS.Pool` recycles objects, colors accept an output table.
* **Batched network**: player state is sent every 50 ms in one message per player; web updates in one call per frame.
* **Virtualized lists**: native and web tables paint only the visible rows (20 000 rows stay smooth).
* **Scheduler**: `PLib.Scheduler.Run(id, fn, { budget = 2 })` spreads long work over several frames (`job:Check()` yields once the budget in milliseconds is spent).
* **Release builds** bundle each addon into a few files: 65 ms to load p_lib and its Lab on a server instead of 500 ms.

## Measuring

| Command | Shows |
|---|---|
| `p_lib boot [n]` | load time by phase and the n slowest files (server or client console) |
| `p_lib profile [seconds]` | time spent in every hook |
| `p_lib netstats` | messages and bytes sent, received and rejected |
| `p_lib_lab bench_*` | measurements of the Lab (web views, shapes, toolkit) |

## Measured on a real server

| Measure | Result |
|---|---|
| Web view opening | 91 ms new page, 8.6 ms from the pool (`p_lib.webPool`) |
| Lua ↔ page round trip | about 5 ms |
| Full-screen animated page at 4K | about 20 ms per frame: avoid |
| Page size limit | 1400 KB |
| Server load, release build | 65 ms |
