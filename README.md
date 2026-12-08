<p align="center">
  <a href="https://patocheongit.github.io/p_lib/"><img src="site/public/logo.png" alt="p_lib" width="128" height="128"></a>
</p>

<h1 align="center">p_lib</h1>

<p align="center"><b>The shared library for Garry's Mod addons</b></p>

<p align="center">
  <a href="https://patocheongit.github.io/p_lib/"><img alt="Documentation" src="https://img.shields.io/badge/docs-online-4f8cff?style=flat-square"></a>
  <a href="https://steamcommunity.com/sharedfiles/filedetails/?id=3851389983"><img alt="Workshop subscribers" src="https://img.shields.io/steam/subscriptions/3851389983?style=flat-square&label=workshop&logo=steam&color=1d4ed8"></a>
  <a href="https://steamcommunity.com/sharedfiles/filedetails/?id=3851389983"><img alt="Workshop last update" src="https://img.shields.io/steam/update-date/3851389983?style=flat-square&label=updated&color=1d4ed8"></a>
  <a href="https://github.com/PatocheOnGit/p_lib/releases"><img alt="Release" src="https://img.shields.io/github/v/release/PatocheOnGit/p_lib?style=flat-square&color=4f8cff"></a>
  <a href="LICENSE"><img alt="License" src="https://img.shields.io/github/license/PatocheOnGit/p_lib?style=flat-square&color=4f8cff"></a>
  <img alt="Garry's Mod" src="https://img.shields.io/badge/Garry%27s%20Mod-GLua-12151c?style=flat-square">
  <a href="https://patocheongit.github.io/p_lib/llms.txt"><img alt="llms.txt" src="https://img.shields.io/badge/llms.txt-available-12151c?style=flat-square"></a>
</p>

<p align="center">
  <a href="https://patocheongit.github.io/p_lib/">Documentation</a> ·
  <a href="https://patocheongit.github.io/p_lib/fr/">Français</a> ·
  <a href="https://patocheongit.github.io/p_lib/ru/">Русский</a> ·
  <a href="https://patocheongit.github.io/p_lib/pt-br/">Português</a> ·
  <a href="https://patocheongit.github.io/p_lib/de/">Deutsch</a> ·
  <a href="https://patocheongit.github.io/p_lib/guide/first-addon">First addon</a> ·
  <a href="https://patocheongit.github.io/p_lib/api/">API</a> ·
  <a href="https://steamcommunity.com/sharedfiles/filedetails/?id=3851389983">Workshop</a>
</p>

A shared library for Garry's Mod addons: the plumbing every addon rewrites (loading, secure networking, settings, translations, permissions, storage, commands), a tested toolkit, world and gameplay tools, and two interface kits that share one design system: native Derma and HTML (Preact on GMod's Chromium).

p_lib loads the addons built on it, in dependency order, with failures isolated. An addon is a manifest plus its files; p_lib gives it a context where every name is already prefixed.

Personal library, MIT licensed. The model addon is `p_lib_lab`, which uses every feature and runs every test.

> p_lib by PatocheOnGit is not related to [PLib by Pika Software](https://github.com/Pika-Software/plib), an older Garry's Mod library archived in 2023.

## On the Steam Workshop

| Item | What it is |
|---|---|
| [**p_lib**](https://steamcommunity.com/sharedfiles/filedetails/?id=3851389983) | The library. Every addon built on it needs it. |
| [**p_lib Lab**](https://steamcommunity.com/sharedfiles/filedetails/?id=3851393586) | Every component, demo and test suite, in game. |

### Built with p_lib

| Addon | What it is |
|---|---|
| [**p_chat**](https://steamcommunity.com/sharedfiles/filedetails/?id=3851692689) | A modern chatbox that replaces the default one: markdown, emoji, private messages, autocomplete, badges and titles. |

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

Server: add the [p_lib Workshop item](https://steamcommunity.com/sharedfiles/filedetails/?id=3851389983) to the server collection (or drop the `p_lib` folder in `garrysmod/addons/`), then the addons that use it. Never install two copies: p_lib reports a release and a development copy installed together.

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
| `luajit tools/check.lua` | static check of every Lua file: syntax, globals (only `PLib`), banned APIs, line endings ; `--root ../my_addon/lua` checks your addon |
| `luajit tests/run.lua` | offline tests: a Garry's Mod simulator runs p_lib, the lab and all their suites ; `luajit ../p_lib/tests/run.lua --addon .` runs your addon's specs |
| `node web/build.mjs [--check] [--watch --serve 5173]` | web runtime and apps into Lua files, staleness check, dev server |

Autocompletion in VS Code: with the Lua Language Server extension, add `"workspace.library": ["path/to/p_lib/luals/library"]` to your addon's `.luarc.json`.

Requirements: LuaJIT 2.1 and Node.js (`npm install` in `web/` brings Preact and esbuild). To ship an addon, create its `.gma` with `gmad.exe` from your Garry's Mod install.

## Licenses

p_lib: MIT. Third-party code and assets (RNDX, Preact, Preact Signals, Saira) keep their licenses, listed in [p_lib/THIRD_PARTY_NOTICES.md](p_lib/THIRD_PARTY_NOTICES.md) and copied into the release bundles.
