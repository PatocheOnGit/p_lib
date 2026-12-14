---
url: https://patocheongit.github.io/p_lib/guide/packs.md
description: >-
  Optional p_lib packs for Garry's Mod: items and inventories, DarkRP and
  vehicle integrations, weapon and entity bases, screens on entities, HTTP.
---

# Packs

Packs are optional parts of p_lib, loaded only when an addon lists them in `uses`.

| Pack | Gives you | Page |
|---|---|---|
| `items` | item registry, inventories with stacks and weight, saved, synced to their owner only | [Items](./items) |
| `integrations` | one API over DarkRP, Helix, NutScript, TTT, CPPI, vehicle addons and admin mods | [Integrations](./integrations) |
| `bases` | a weapon base and an entity base with synced variables, predicted cooldowns, use rules | [Bases](./bases) |
| `screens` | a web app drawn on an entity, used with the crosshair and E | [Screens](./screens) |
| `http` | outgoing requests from the server (allowlisted), image downloads for clients | [HTTP](./http) |
| `data` | key-value data per addon and per player, safe JSON files, settings export | [Storage and data](./storage#key-value-data-data-pack) |

```lua
uses = { "ui", "items", "integrations" }
```
