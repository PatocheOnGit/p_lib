# Changelog

## 1.1.0 (2026-12-06)

Added:

- `player` network codec: a player sent as its entity index on just enough bits for the server's slot count (8 on a 128-slot server instead of 16 for `ent`). Anything that is not a valid player is refused before your handler; `optional = true` accepts nobody (`NULL`).
- Image hosts declared by addons: `A.Images.Hosts({ "cdn.example.org" })` creates the addon's own `<id>.imageHosts` setting and `A.Images.Get(url)` downloads from it. `p_lib.addonImageHosts` turns every addon list off at once; `p_lib hosts` lists every host the server and players may reach.
- `gmsv_reqwest` and `gmsv_chttp`: when one of these binary modules is installed, server HTTP requests go through it (better TLS support and error messages). Setting `p_lib.httpBackend` (`auto`, `reqwest`, `chttp`, `gmod`).
- `PLib.Util.Platform()` (`win32`, `win64`, `linux`, `linux64`, `osx64`) and `PLib.Util.BinaryModule(name)`; `p_lib status` shows the platform.
- `tools/check.lua` checks any addon: `--root <folder>`, `--global <Name>`, `--allow <api>=<file>`, and can be run from another folder.
- `tests/run.lua --addon <folder>` runs an addon's own specs (`<folder>/tests/spec/`) in the simulator with p_lib; `helpers.noFailures(w)` also fails on errors p_lib caught and logged.
- Simulator: `FrameNumber`, `isentity`, `color_black`, `SortedPairs`, `SortedPairsByValue`, `GetTimeoutInfo`, `GetHostName`, `RunGameUICommand`, `sound.*`, `system.*`, `jit.arch`, `game.MaxPlayers`, `game.GetIPAddress`, `chat.PlaySound`, `util.IsBinaryModuleInstalled`, `Panel:CursorPos`, text entries where `SetText` and `GetValue` agree, `Player:GetActiveWeapon/IsMuted/SetMuted/ShowProfile`.

Changed:

- Web bundles target Chromium 80, the version of the 64-bit Linux and macOS clients, instead of 86. The build refuses the JavaScript APIs Chromium 80 lacks and fails if the output contains syntax it cannot parse.
- A missing MySQLOO module now names the exact file the server needs (`gmsv_mysqloo_win64.dll`, `gmsv_mysqloo_linux64.dll`...), now that GMod runs 64-bit by default.

Fixed:

- `PLib.Slider` raised `invalid option '%.-' to 'format'` on every frame when its step was 1 or more (every integer setting in the settings hub), because the computed number of decimals could be `-0`.
- `PLib.Format.Number` now accepts negative, fractional or `-0` decimal counts instead of building an invalid format string.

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
