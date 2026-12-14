# Changelog

## 1.2.3 (2026-12-14)

Security:

- Settings can be declared `secret = true` (passwords, tokens, webhooks): their value is never written to the console log nor sent to players, `p_lib config` shows `<hidden>`, and the settings hub only lets editors type a new value. Text settings whose name contains `password`, `token`, `secret`, `webhook` or `apikey` are hidden from logs even without the flag. A setting cannot be both `secret` and `replicated`.

Fixed:

- Settings larger than one network message (64 KB, a long list for example) broke the sync to players. Settings are now sent compressed and cut in pieces, whatever their size.
- MySQL: the first queries after an update that adds a column could run before the column existed. Queries on a table now wait until it is created and altered.
- A web view whose panel was removed with its parent window stayed open in memory. It now closes with its panel.
- Entity screens (`screens` pack) disappeared after a client full update.
- `UI.ScaledTall` and `UI.ScaledWide` on the same panel, or next to the panel's own `ScaleChanged` listener, replaced each other: only one followed a change of interface scale.
- An animation started from the end callback of another one could raise an error; event listeners added while an event is emitted are handled the same way.
- `json` net fields above 8 KB are compressed, and a field still too large gives a clear error instead of an engine error.

Performance:

- A changed setting is sent alone, not with every other setting, to every player.
- Player preferences (`Prefs.Get`) are decoded only when their value changes, and the interface language is computed once until it changes.
- `Storage.Batch(fn)` (and `A.Storage.Batch`) groups SQLite writes in one transaction. Used by `p_lib config_import` and by the inventory saves at shutdown.
- `PLib.Capability` detects each integration once until `Capabilities.Refresh()` instead of on every call.
- Entity screens load their web page only when a player comes in range, at most `p_lib.screensMax` (6) at once, and unload it after `p_lib.screensUnload` (10) seconds out of range. `Screens.Live()` counts the loaded ones.

## 1.2.2 (2026-12-10)

Added:

- `p_lib report`: one summary to copy when asking for help (p_lib and GMod versions, platform, gamemode, storage, CAMI, modules, binary modules, addons, integrations, problems), also saved to `data/p_lib/report.txt`. No address, password or hostname.
- Settings hub: text fields now save when they lose focus, not only on Enter.
- Definitions for the Lua Language Server (`luals/`): autocompletion, documentation and type checks in VS Code for `PLib.*`, the addon context `A.*` and the definition tables (settings, preferences, net messages, requests, commands, storage, manifest).

Changed:

- A request (`Net.RegisterRequest`) sent too often now answers `rate` instead of timing out. The network limit is twice the request's own, so a flooding client gets a few `rate` answers, then nothing.
- Toasts print the addon's name in the console instead of always `[p_lib]`.

Fixed:

- A dropdown opened near the right edge of the screen could overflow once its menu was widened to the dropdown's width.

Translations:

- Russian, Brazilian Portuguese and German for every text of p_lib and p_lib Lab (`ru`, `pt-br`, `de`), with the Russian plural forms.
- Documentation site in Russian, Brazilian Portuguese and German: home page, menus, and the guide pages from the overview to the world tools (install, first addon, concepts, manifest, context, settings, translations, networking, storage, commands). The other pages link to the English version.

## 1.2.1 (2026-12-08)

Fixed:

- Security: `PLib.Audio.IsAllowedURL` accepted `https://allowed.com@other.com/...`, so a stream could reach a host outside `p_lib.audioDomains`. URLs with credentials, spaces, line breaks or backslashes are now refused.
- Console commands now read the raw command line: the engine split arguments on `:`, so SteamIDs (`STEAM_0:1:123`) and URLs typed in the console arrived in pieces.
- `p_lib config <key> <value>` can set a text setting that looks like a number (`p_lib config p_lib.workshopId "123456789"` was refused).
- A request (`Net.RegisterRequest`) refused for lack of privilege now answers `denied` right away instead of timing out after 10 seconds.
- When MySQL could not be reached, queued queries on shared tables ran on SQLite before those tables were created ("no such table" at the first start).
- Settings hub: changing or resetting a player preference now refreshes its row (reset button, value shown).
- Event listeners owned by removed panels are cleaned up as new ones are added; they were kept until the next change of the menu size.
- Simulator: the console splits `{ } ( ) ' :` into separate arguments, like the engine.

## 1.2.0 (2026-12-07)

Added:

- Settings hub: settings are grouped under a heading per category, with an optional description under each label (`config.<key>.desc`) and readable labels for the choices of `enum` settings (`config.<key>.<value>`). Category headings come from `config.category.<category>`, then from p_lib's own labels.
- `PLib.Table`: columns can hide on narrow windows (`minWidth`) or draw their own cells (`paint(row, x, y, w, h, hovered, selected)`); `VisibleColumns(width)`.
- `PLib.TextEntry:SetLeadingIcon(name)`: an icon at the start of the field, for search boxes.
- Translations: `[""]` in a language table is the label of the group itself, so `mode = { [""] = "Mode", desc = "..." }` gives `mode` and `mode.desc`.
- "My preferences" is written for players: the language is now in the list, preferences are grouped (General, Interface, Sound, Controls, Performance, then one group per addon) with a plain label and description, the technical convar names are hidden, keys are picked by pressing them, volumes and sizes show percentages, the theme is a list, and an empty value reads "Server default". Developer-only and unavailable options are hidden. The page follows a language change right away.
- Preferences accept `widget` (`percent`, `key`, `language`, `theme`), `order`, `visible`, `hidden` and `advanced`, and read `prefs.<key>`, `prefs.<key>.desc` and `prefs.<key>.<value>` from the addon's language files.
- `PLib.Slider:SetFormat(fn)` to display the value differently.
- Simulator: player methods used by admin addons (`IPAddress`, `OwnerSteamID64`, `EyeAngles`, `Freeze`, `SetMoveType`, `KillSilent`, `Kick`, god mode, model, bodygroups...), `util.SHA256`, `sql.TableExists`, `CreateMaterial`, `vector_origin`, `angle_zero`, and the `CONTENTS_*`, `MASK_*`, `MOVETYPE_*`, `RENDERGROUP_*`, `RENDERMODE_*` constants.

Fixed:

- `helpers.noFailures` and `World:Errors` missed addons that failed to load, so their tests passed.
- A `[""]` key in a language table produced a key ending with a dot that was never found, with no warning.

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
