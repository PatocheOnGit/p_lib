---
url: https://patocheongit.github.io/p_lib/reference/settings.md
description: >-
  Every p_lib server setting and player preference for Garry's Mod, with type,
  default value, range and replication.
---

# Settings

Server settings of p_lib, edited in the hub (`p_lib menu`), with `p_lib config <key> <JSON>`, or exported with `p_lib config_export p_lib`. Editing needs the `p_lib.config` privilege. **Replicated** settings are sent to players; the others never leave the server.

Settings of a module or pack only exist when an addon loads it.

## General

| Key | Type | Default | Range | Replicated | Meaning |
|---|---|---|---|---|---|
| `p_lib.language` | enum | `"en"` | en, fr | yes | Server language |
| `p_lib.useGameLanguage` | bool | `false` |  | yes | Use each player's game language |
| `p_lib.chatCommands` | bool | `true` |  |  | Chat commands |
| `p_lib.chatPrefixes` | list | `["!","/"]` |  |  | Chat command prefixes |

## Content

| Key | Type | Default | Range | Replicated | Meaning |
|---|---|---|---|---|---|
| `p_lib.contentDelivery` | enum | `"workshop"` | workshop, none |  | Content delivery |
| `p_lib.workshopId` | string | `""` |  |  | Workshop item of p_lib |

## Security

| Key | Type | Default | Range | Replicated | Meaning |
|---|---|---|---|---|---|
| `p_lib.permissionOverrides` | map | `{}` |  |  | Privilege overrides (without an admin mod) |
| `p_lib.clientDiagnostics` | bool | `false` |  | yes | Report client errors to the server console |

## Network

| Key | Type | Default | Range | Replicated | Meaning |
|---|---|---|---|---|---|
| `p_lib.streamChunksPerSecond` | int | `8` | 1 to 64 |  | Large transfer speed (chunks per second) |

## Interface (ui)

| Key | Type | Default | Range | Replicated | Meaning |
|---|---|---|---|---|---|
| `p_lib.uiTheme` | string | `"dark"` |  | yes | Default theme |
| `p_lib.uiThemeChoice` | bool | `true` |  | yes | Players can pick their theme |
| `p_lib.uiAccent` | color | `Color(124, 158, 255)` |  | yes | Accent color |
| `p_lib.uiShaders` | bool | `true` |  | yes | Shader-based rounded shapes |
| `p_lib.toasts` | bool | `true` |  | yes | p_lib notifications |
| `p_lib.toastPosition` | enum | `"right"` | right, left, top, bottom | yes | Notification position |
| `p_lib.toastSeconds` | int | `5` | 2 to 20 | yes | Notification duration (seconds) |
| `p_lib.restyleDerma` | bool | `false` |  | yes | Restyle GMod popups |
| `p_lib.fontFallbackLanguages` | list | `["ru","uk","bg","el","ja","ko","zh"]` |  | yes | Languages that use the fallback font |

## Web (web)

| Key | Type | Default | Range | Replicated | Meaning |
|---|---|---|---|---|---|
| `p_lib.webEnabled` | bool | `true` |  | yes | Web interfaces (HTML) |
| `p_lib.webPool` | int | `1` | 0 to 4 | yes | Preloaded web pages (faster opening, uses memory) |
| `p_lib.webImageHosts` | list | `[]` |  | yes | Allowed remote image hosts in web interfaces |

## World (world)

| Key | Type | Default | Range | Replicated | Meaning |
|---|---|---|---|---|---|
| `p_lib.zoneInterval` | number | `0.25` | 0.1 to 5 |  | Zone check interval (seconds) |
| `p_lib.afkSeconds` | int | `300` | 0 to 86400 | yes | AFK after (seconds, 0 = off) |
| `p_lib.audioDomains` | list | `[]` |  | yes | Allowed audio stream domains |

## Integrations (pack)

| Key | Type | Default | Range | Replicated | Meaning |
|---|---|---|---|---|---|
| `p_lib.integrationsDisabled` | list | `[]` |  | yes | Disabled integrations (ids, see p_lib integrations) |

## HTTP and images (pack)

| Key | Type | Default | Range | Replicated | Meaning |
|---|---|---|---|---|---|
| `p_lib.httpEnabled` | bool | `false` |  |  | Allow outgoing HTTP requests from the server |
| `p_lib.httpHosts` | list | `[]` |  |  | Hosts the server may call (example.com or \*.example.com) |
| `p_lib.httpTimeout` | int | `10` | 1 to 60 |  | HTTP timeout (seconds) |
| `p_lib.httpMaxBytes` | int | `1048576` | 1024 to 8388608 |  | Largest accepted HTTP response (bytes) |
| `p_lib.httpPerMinute` | int | `30` | 1 to 600 |  | HTTP requests per minute and per addon |
| `p_lib.httpBackend` | enum | `"auto"` | auto, reqwest, chttp, gmod |  | HTTP backend (auto uses gmsv_reqwest or gmsv_chttp when installed) |
| `p_lib.imageHosts` | list | `[]` |  | yes | Hosts players may download images from |
| `p_lib.imageMaxBytes` | int | `2097152` | 16384 to 8388608 | yes | Largest downloaded image (bytes) |
| `p_lib.addonImageHosts` | bool | `true` |  | yes | Allow the image hosts declared by addons (see p_lib hosts) |

## Items (pack)

| Key | Type | Default | Range | Replicated | Meaning |
|---|---|---|---|---|---|
| `p_lib.itemsSlots` | int | `24` | 1 to 256 | yes | Slots in a player inventory |
| `p_lib.itemsMaxWeight` | number | `50` | 0 to 100000 | yes | Maximum weight of a player inventory (0 = no limit) |

## Screens (pack)

| Key | Type | Default | Range | Replicated | Meaning |
|---|---|---|---|---|---|
| `p_lib.screensDistance` | int | `700` | 64 to 4096 | yes | Distance at which web screens are drawn |
| `p_lib.screensFps` | int | `30` | 1 to 60 | yes | Refresh rate of web screens (per second) |
| `p_lib.screensMax` | int | `6` | 1 to 32 | yes | Web screens loaded at the same time on a player's game |
| `p_lib.screensUnload` | int | `10` | 0 to 600 | yes | Seconds out of range before a web screen is unloaded |

## Player preferences

Client convars, saved by the game, validated by their schema, listed in the hub under "My preferences".

| Convar | Type | Default | Range | Meaning |
|---|---|---|---|---|
| `p_lib_language` | string | `""` |  | interface language of this player (empty = server language) |
| `p_lib_palette_key` | int | `0` | 0 to 512 | key that opens the command palette (button code, 0 = none; or bind a key to p_lib palette) |
| `p_lib_screens_disable` | bool | `false` |  | hide web screens on entities (saves performance) |
| `p_lib_ui_blur` | bool | `true` |  | blur behind windows |
| `p_lib_ui_derma` | bool | `true` |  | restyle GMod popups when the server allows it |
| `p_lib_ui_motion` | bool | `true` |  | interface animations |
| `p_lib_ui_scale` | number | `1` | 0.8 to 1.25 | interface scale (0.8 - 1.25) |
| `p_lib_ui_theme` | string | `""` |  | interface theme (empty = server default) |
| `p_lib_volume_effects` | number | `1` | 0 to 1 | effects volume (0 - 1) |
| `p_lib_volume_music` | number | `1` | 0 to 1 | music volume (0 - 1) |
| `p_lib_volume_ui` | number | `1` | 0 to 1 | ui volume (0 - 1) |
| `p_lib_web_dev` | string | `""` |  | dev server URL for web apps (needs developer 1, localhost only) |
| `p_lib_web_disable` | bool | `false` |  | never use web interfaces (native fallback) |

Addon keys bound with `PLib.Input.Action` are preferences too (`<prefix>_key_<action>`), read by the server through userinfo.

Debug logs: `p_lib_debug 1` (server) and `p_lib_debug_cl 1` (client).
