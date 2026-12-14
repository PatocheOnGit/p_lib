---
url: https://patocheongit.github.io/p_lib/api.md
description: >-
  p_lib API reference for Garry's Mod Lua (GLua): kernel, toolkit, services,
  world, native UI, web UI, packs and tests.
---

# API reference

Everything lives under the `PLib` global. Prefer your addon context (`PLib.Get(id)`) for settings, network, storage, commands and translations: it prefixes names for you ([The addon context](/guide/context)).

| Page | Content | Loaded |
|---|---|---|
| [Kernel](./kernel) | `Util`, `Log`, `Version`, `Events`, `RateLimit`, `Loader`, addons | always |
| [Toolkit](./toolkit) | `Math`, `Vec`, `Geom`, `Color`, `Format`, `Time`, `DS`, `Async`, `Serialize`, `Text`, `Random`, `Progression` | always |
| [Services](./services) | `Schema`, `I18n`, `Config`, `Prefs`, `Perm`, `Net`, `Sync`, `Notify`, `Storage`, `Commands`, `Scheduler`, `Capabilities`, `Content` | always |
| [World](./world) | `Trace`, `Spatial`, `Zones`, `Entities`, `State`, `Players`, `Input`, `Clock`, `Chat`, `Audio`, `Diag`, `World3D`, `Camera`, `Effects` | `uses = { "world" }` |
| [Native UI](./ui) | `UI`, `Theme`, `Fonts`, `Icons`, `Draw`, `Shapes`, `Anim`, `Layout`, components, `Toasts`, `Hub`, `Palette`, `Derma` | `uses = { "ui" }` |
| [Web UI](./web) | `Web` (Lua) and `@p_lib/web` (JavaScript) | `uses = { "web" }` |
| [Packs](./packs) | `Integrations`, `Http`, `Images`, `Data`, `Files`, `Items`, `Bases`, `Screens` | per pack |
| [Tests and benchmarks](./dev) | `Test`, `Bench` | `uses = { "dev" }` |

Reference tables: [settings](/reference/settings), [commands](/reference/commands), [hooks](/reference/hooks).

## Conventions

* **Realm** columns: `sh` both, `sv` server, `cl` client.
* Functions that take an `out` argument write the result into it and return it: no allocation.
* Functions returning a **promise** return a `PLib.Async` promise (`:Then(onOk, onError)`, `:Catch`, `:Finally`, `PLib.Async.Await` inside `PLib.Async.Run`).
* Callbacks are protected: an error in your callback is logged, it never breaks p_lib.
