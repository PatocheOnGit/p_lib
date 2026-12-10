---
url: https://patocheongit.github.io/p_lib/reference/commands.md
description: >-
  Every p_lib console command for Garry's Mod servers: status, boot time,
  settings, export and import, tests, profiling, network stats.
---

# Commands

Type them in the console (`p_lib <sub> ...`). Commands marked **client** run on the player's side; the others run on the server (typed by a player, the line is forwarded and checked there). `p_lib help` lists what you may use.

| Command | Privilege | Runs | What it does |
|---|---|---|---|
| `p_lib status` | `p_lib.status` | server | Addons, versions and storage driver |
| `p_lib report` | `p_lib.status` | server | One summary to copy when asking for help (versions, platform, storage, problems), also saved to `data/p_lib/report.txt`; no address, password or hostname |
| `p_lib boot [count]` | `p_lib.status` | where typed | Time spent loading p_lib: phases and slowest files |
| `p_lib version` | everyone | where typed | p_lib version |
| `p_lib config [key] [value]` | `<namespace>.config` of the setting | server | List or change settings (JSON value) |
| `p_lib config_reset <key>` | `<namespace>.config` of the setting | server | Reset a setting to its default value |
| `p_lib languages` | everyone | where typed | Available languages |
| `p_lib test [filter] [where]` | `p_lib.dev` | server | Run the in-game test suites |
| `p_lib palette` | everyone | client | Open the command palette (bind a key to p_lib palette) |
| `p_lib menu [page]` (chat `!plib`) | everyone | server | Open the settings hub |
| `p_lib profile [seconds]` | `p_lib.dev` | where typed | Measure the time spent in every hook (server or client) |
| `p_lib netstats` | `p_lib.dev` | server | Network messages sent, received and rejected |
| `p_lib integrations` | `p_lib.status` | server | Integrations with other addons and gamemodes |
| `p_lib hosts` | `p_lib.status` | server | Hosts the server and players may reach (HTTP, images, per addon) and the HTTP backend |
| `p_lib config_export <namespace>` | `<namespace>.config` | server | Save the changed settings of a namespace to data/p_lib/exports/ |
| `p_lib config_import <namespace>` | `<namespace>.config` | server | Load the settings of a namespace from data/p_lib/exports/ |

## Examples

```
p_lib config                               list the settings you may edit
p_lib config p_lib.toastSeconds 8
p_lib config p_lib.httpHosts ["discord.com"]
p_lib config_reset p_lib.toastSeconds
p_lib test p_lib_lab client                run the client suites of the Lab
p_lib boot 20                              20 slowest files
p_lib profile 10                           hook costs over 10 seconds
```

## Addon commands

Each addon has its own command (`command` in the manifest, the addon id by default): `my_addon help` lists its subcommands. The Lab uses `p_lib_lab` (`p_lib_lab run`, `gallery`, `web`, `demo_*`, `bench_*`).
