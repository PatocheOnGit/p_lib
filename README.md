# p_lib

**Documentation: https://patocheongit.github.io/p_lib/** (guide, API reference, examples; [llms.txt](https://patocheongit.github.io/p_lib/llms.txt) for AI assistants)

A shared library for Garry's Mod addons: the plumbing every addon rewrites (loading, secure networking, settings, translations, permissions, storage, commands), a tested toolkit, world and gameplay tools, and two interface kits that share one design system: native Derma and HTML (Preact on GMod's Chromium).

p_lib loads the addons built on it, in dependency order, with failures isolated. An addon is a manifest plus its files; p_lib gives it a context where every name is already prefixed.

Personal library, MIT licensed. The model addon is `p_lib_lab`, which uses every feature and runs every test.

## What is inside

| Layer | Content |
|---|---|
| Kernel | addon loader (manifests, semver, topological order, isolation), contexts, logs, events, rate limits |
| Services | schemas, settings (server truth, replicated, saved), player preferences, translations with plurals, permissions (CAMI when present), typed and bounded network with requests and streams, client ready handshake, storage (SQLite, MySQLOO, memory), commands and chat commands, scheduler, capabilities |
| Toolkit | math and easings, in-place vectors, geometry, colors (OKLab palettes), formats, durations, data structures, promises, safe JSON for JavaScript, text and fuzzy search, seeded random and loot tables, progression curves |
| `world` | traces and free spots, spatial grid, zones, entities, per-player state with visibility rules (self, all, privilege, nearby), AFK and cooldowns, rebindable actions and hold-to-interact, synced clock and countdowns, colored chat, audio, diagnostics, 3D2D labels and markers, camera paths, effects |
| `ui` | scale, generated themes, fonts, icons, RNDX shapes with a fallback, 24 components, toasts, settings hub, command palette, charts |
| `web` | Preact + signals runtime shipped once, validated bridge batched per frame, strict CSP, native portals (avatars, models), page pool, fallback, dev server with live reload |
| Packs | `integrations` (DarkRP, Helix, NutScript, TTT, CPPI, vehicles, admin mods), `http` (server-side allowlisted requests, image cache), `data` (key-value, safe JSON files, settings export), `items` (inventories synced to their owner), `bases` (weapon and entity bases), `screens` (web apps on entities) |

## Install

Server: subscribe the server collection to the p_lib Workshop item (or drop the `p_lib` folder in `garrysmod/addons/`), then the addons that use it. Never install two copies: p_lib reports a release and a development copy installed together.

```
p_lib status          addons, versions, storage driver
p_lib boot            load time by phase and slowest files
p_lib menu            settings hub (also !plib)
p_lib palette         command palette (bind a key to it)
p_lib integrations    detected gamemodes and addons
```

## Build an addon on it

Start with the [online guide](https://patocheongit.github.io/p_lib/guide/first-addon) and the [API reference](https://patocheongit.github.io/p_lib/api/). `p_lib_lab/` is the complete example. The site sources are in `site/` (VitePress: `npm install` then `npm run dev`).

## Development

| Command | What it does |
|---|---|
| `luajit tools/check.lua` | static check of every Lua file: syntax, globals (only `PLib`), banned APIs, line endings |
| `luajit tests/run.lua` | offline tests: a Garry's Mod simulator runs p_lib, the lab and all their suites |
| `node web/build.mjs [--check] [--watch --serve 5173]` | web runtime and apps into Lua files, staleness check, dev server |

Requirements: LuaJIT 2.1 and Node.js (`npm install` in `web/` brings Preact and esbuild). To ship an addon, create its `.gma` with `gmad.exe` from your Garry's Mod install.

## Licenses

p_lib: MIT. Third-party code and assets (RNDX, Preact, Preact Signals, Saira) keep their licenses, listed in [p_lib/THIRD_PARTY_NOTICES.md](p_lib/THIRD_PARTY_NOTICES.md) and copied into the release bundles.
