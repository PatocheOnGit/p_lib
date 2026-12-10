---
url: https://patocheongit.github.io/p_lib/guide/install.md
description: >-
  Install p_lib on a Garry's Mod server: Workshop item, commands, permissions
  with CAMI admin mods, SQLite or MySQL storage, settings hub.
---

# Install (server owners)

p_lib does nothing on its own: you install it because an addon needs it.

## On a server

1. Add the [**p\_lib** Workshop item](https://steamcommunity.com/sharedfiles/filedetails/?id=3851389983) to your server collection (or copy the `p_lib` folder into `garrysmod/addons/`).
2. Add the addons built on p_lib the same way.
3. Restart the server. The console shows:

```
[p_lib] v1.2.2 loaded in 65.0 ms (1 addon)
```

p_lib sends its own Workshop item to players (fonts and icons) through `resource.AddWorkshop`. When it is installed from the Workshop it finds its item id by itself; with a local copy, give it the id: `p_lib config p_lib.workshopId "123456789"`.

::: warning Keep a single copy
Do not install p_lib twice (Workshop item and folder, or two versions). p_lib detects it and reports it in the console, to superadmins and in `p_lib status`.
:::

::: tip Try it
[p_lib Lab](https://steamcommunity.com/sharedfiles/filedetails/?id=3851393586) shows every component and runs every test in game. [p_chat](https://steamcommunity.com/sharedfiles/filedetails/?id=3851692689), a full chatbox, is the first addon built on p_lib.
:::

## Useful commands

| Command | What it does |
|---|---|
| `p_lib status` | addons, versions, load state, storage driver |
| `p_lib menu` or `!plib` in chat | settings hub: your preferences, and the server settings of every addon you may edit |
| `p_lib palette` | command palette (bind a key to it, or set `p_lib_palette_key`) |
| `p_lib config <key> <JSON>` | change a setting from the console |
| `p_lib config_export <addon>` / `config_import <addon>` | save or restore the settings of an addon in `data/p_lib/exports/` |
| `p_lib integrations` | gamemodes and addons detected (DarkRP, ULX, vehicles...) |
| `p_lib boot` | load time by phase and slowest files |
| `p_lib report` | summary to copy when asking for help, also saved in `data/p_lib/report.txt` |

The complete list is in the [commands reference](/reference/commands).

## Permissions

When an admin mod with CAMI support is installed (ULX, SAM, sAdmin, xAdmin, DarkRP's FAdmin), p_lib registers its privileges there: grant them like any other. Without CAMI, p_lib uses the usergroups (`user`, `admin`, `superadmin`) and the `p_lib.permissionOverrides` setting.

Every addon gets a `<addon>.config` privilege (superadmin by default) to edit its server settings.

## Database

p_lib stores its data in the server's SQLite database by default. To use MySQL (MySQLOO module required), create `garrysmod/data/p_lib/database.json`:

```json
{ "driver": "mysql", "host": "127.0.0.1", "port": 3306, "user": "gmod", "password": "...", "database": "gmod" }
```

Tables are created and new columns added automatically. Install the MySQLOO build that matches the server: GMod runs 64-bit by default, so that is usually `gmsv_mysqloo_win64.dll` or `gmsv_mysqloo_linux64.dll`. `p_lib status` shows the platform, and the console names the missing file.

## Outside world

Everything that reaches outside the game is **off by default**:

* outgoing HTTP requests (`p_lib.httpEnabled`, allowed hosts in `p_lib.httpHosts`);
* image downloads for players (`p_lib.imageHosts`);
* audio streams (`p_lib.audioDomains`).
