---
url: https://patocheongit.github.io/p_lib/guide.md
description: >-
  p_lib is an open-source Lua library for Garry's Mod (GMod) addons: loader,
  secure networking, settings, translations, storage, gameplay tools, native and
  HTML UI kits.
---

# What is p_lib

p_lib is a library for Garry's Mod addons. Every addon ends up rewriting the same plumbing: loading files in the right order, network messages that cheaters cannot abuse, settings that are saved and sent to players, translations, permissions, a database layer, console commands. p_lib does that once, tested, and gives each addon a ready-made **context** where everything is already prefixed with the addon's name.

On top of that plumbing it brings:

* a **toolkit** of pure functions (math and easings, vectors, geometry, colors, formats, durations, data structures, promises, fuzzy search, seeded random, progression curves), tested outside the game;
* **world and gameplay tools**: traces, spatial queries, zones, per-player state with visibility rules, rebindable keys and hold-to-interact, a synced clock, 3D2D labels and markers, camera paths, effects;
* a **native UI kit** (Derma) and an **HTML UI kit** (Preact on GMod's Chromium) that share one theme, one scale and one set of icons;
* optional **packs**: items and inventories, integrations with gamemodes and addons (DarkRP, Helix, vehicles, admin mods), weapon and entity bases, web screens on entities, outgoing HTTP.

## How it works in one picture

```
your_addon/
├─ lua/p_lib_addons/your_addon.lua   manifest: files, dependencies, modules used
└─ lua/your_addon/                   your code, realm from the file prefix (sh_, sv_, cl_)
```

p_lib finds every manifest, sorts the addons by dependency, loads only the modules they ask for, then loads each addon with a context:

```lua
local A = PLib.Get("your_addon")

A.Config.Define("price", { type = "int", default = 50, min = 0, max = 10000, replicated = true })
A.Net.Register("buy", { dir = "toServer", privilege = "use", rate = { 3, 1 }, fields = { { "item", "str", 32 } } })
A.Commands.Add("give", { privilege = "admin", args = { { "target", "player" } }, run = function(ctx, args) ... end })
print(A.L("shop.title"))
```

## The model addon

The repository contains **p\_lib Lab**, an addon that uses every part of the library, runs every test suite in game and shows every component. When in doubt, look at how the lab does it: [`p_lib_lab/`](https://github.com/PatocheOnGit/p_lib/tree/main/p_lib_lab).

::: info Not the same PLib
p_lib by PatocheOnGit is not related to [PLib by Pika Software](https://github.com/Pika-Software/plib), an older Garry's Mod library archived in 2023.
:::

## Next steps

* Running a server: [Install](./install).
* Writing an addon: [Your first addon](./first-addon), then [Core concepts](./concepts).
* Looking for a function: [API reference](/api/).
