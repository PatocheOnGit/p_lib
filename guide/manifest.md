---
url: https://patocheongit.github.io/p_lib/guide/manifest.md
description: >-
  Reference of the p_lib addon manifest for Garry's Mod: id, version,
  dependencies and semver ranges, modules, Workshop content, files and drop-in
  folders.
---

# Manifest

One file per addon, `lua/p_lib_addons/<id>.lua`, returning a table.

```lua
return {
    id = "my_addon",
    name = "My addon",
    version = "1.2.0",
    prefix = "mad",
    command = "my_addon",
    requires = { p_lib = "^1.0", other_addon = "^2.0" },
    after = { "vigil?" },
    uses = { "ui", "web", "items" },
    content = { "self" },
    root = "my_addon/",
    files = { "sh_settings.lua", "sv_logic.lua", "cl_ui.lua", "web/*", "tests/*" },
    dropins = { "my_addon_ext/" },
}
```

| Field | Required | Meaning |
|---|---|---|
| `id` | yes | `[a-zA-Z][a-zA-Z0-9_]*`, 32 characters max, unique; `p_lib` is reserved |
| `version` | yes | `x.y.z` |
| `root` | yes | folder under `lua/`, ending with `/` |
| `name` | | display name (logs, hub) ; defaults to the id |
| `prefix` | | short prefix for network messages, convars and tables ; defaults to the id, 16 characters max |
| `command` | | console command of the addon ; defaults to the id |
| `requires` | | `{ p_lib = range, other_id = range }` ; the addon is skipped if a dependency is missing, failed or too old |
| `after` | | soft ordering: load after these addons if present (`?` marks them optional) |
| `uses` | | optional p_lib modules and packs (see [Core concepts](./concepts#modules-and-packs)) |
| `content` | | Workshop items to send to players: ids, or `"self"` for the addon's own item (found automatically) |
| `files` | | files to load in order, relative to `root` ; `folder/*` loads a folder alphabetically |
| `dropins` | | folders under `lua/` that other addons may fill, loaded after `files` |

## Version ranges

| Range | Accepts |
|---|---|
| `^1.2` | 1.2.0 and above, below 2.0.0 (in 0.x: same minor) |
| `~1.2.0` | 1.2.x |
| `>=1.2` | 1.2.0 and above |
| `1.2.3` | exactly 1.2.3 |
| `*` | anything |

## Language files

`lua/<root>lang/<code>.lua` files are loaded before `files` into the addon's namespace. See [Translations](./i18n).

## A clear message when p_lib is missing

Copy the Lab's 10-line autorun into `lua/autorun/<id>_check.lua`: it prints a message (and tells superadmins) when p_lib is not installed or refused to load the addon.

```lua
hook.Add("InitPostEntity", "my_addon.check", function()
    if PLib and PLib.Get and PLib.Get("my_addon") then return end
    local text = PLib and "My addon did not load: type p_lib status in the server console" or "My addon needs the p_lib addon"
    MsgC(Color(255, 90, 90), "[My addon] ", Color(255, 255, 255), text, "\n")
end)
```
