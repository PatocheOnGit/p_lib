# Changelog

## Unreleased

- Fixed: `PLib.Slider` raised `invalid option '%.-' to 'format'` on every frame when its step was 1 or more (every integer setting in the settings hub), because the computed number of decimals could be `-0`.
- Fixed: `PLib.Format.Number` now accepts negative, fractional or `-0` decimal counts instead of building an invalid format string.

## 1.0.0 (2026-12-05)

First stable version.

- Kernel and services: addon loader with manifests, contexts, settings, preferences, translations with plurals, permissions, typed network with requests and streams, storage, commands, scheduler, capabilities.
- Toolkit: math, vectors, geometry, colors, formats, time, data structures, promises, serialization, text, random, progression.
- `world` module: traces, spatial queries, zones, entities, player state (self, all, privilege, nearby, none), players, input, clock, chat, audio, diagnostics, 3D2D, camera, effects.
- `ui` module: themes, fonts, icons, RNDX shapes, 24 components, charts, toasts, settings hub, command palette, Derma restyle.
- `web` module: Preact runtime, bridge, components, charts, command palette, portals, pool, fallback, dev server.
- Packs: integrations, http, data, items, bases, screens.
- Release builds: Lua bundled into a few files per addon (server load 516 ms → 65 ms), mixed copies reported.
- Fixed: refused requests that declared reply fields never answered (refusals now use `<name>.fail`).
