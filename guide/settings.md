---
url: https://patocheongit.github.io/p_lib/guide/settings.md
description: >-
  Server settings, player preferences and permissions in Garry's Mod with p_lib:
  schemas, replication, settings hub, CAMI privileges, admin mod integration.
---

# Settings, preferences, permissions

## Server settings

```lua
A.Config.Define("price", { category = "shop", type = "int", default = 50, min = 0, max = 100000, replicated = true })
A.Config.Define("currency", { category = "shop", type = "string", maxLength = 8, default = "$", replicated = true })
A.Config.Define("mode", { category = "shop", type = "enum", values = { "normal", "sale" }, default = "normal" })
A.Config.Define("banned", { category = "shop", type = "list", of = { type = "string", maxLength = 32 }, maxItems = 64, default = {} })
A.Config.Define("accent", { category = "look", type = "color", default = Color(79, 140, 255), replicated = true })

local price = A.Config.Get("price")
A.Config.OnChanged("price", "my_addon.cache", function(value, before) rebuildPrices() end)
```

* The **server is the source of truth**. Values are saved in the database and survive restarts.
* `replicated = true` sends the value to every player; other settings only go to the players allowed to edit them.
* `secret = true` (passwords, tokens, webhooks): the value is never logged nor sent to players, and the menu only lets editors replace it. Text settings whose name contains `password`, `token`, `secret`, `webhook` or `apikey` are hidden from logs too.
* Every value goes through its schema: a bad value from a command, the hub or an import is refused.
* Priority: value saved in the database, then `A.Config.Override(key, value)` from your code, then the default.
* Server owners edit settings in the hub (`p_lib menu`) or with `p_lib config my_addon.price 75`. Editing needs the `my_addon.config` privilege.

Label each setting in your language files under `config.<key>`; the hub shows the label in the player's language. Optional extras, shown when they exist:

* `config.<key>.desc`: a description under the label;
* `config.<key>.<value>`: the label of each choice of an `enum` setting;
* `config.category.<category>`: the heading of each category (the `category` field of the setting, `general` by default).

```lua
-- lua/my_addon/lang/en.lua
return {
    config = {
        mode = { [""] = "Mode", desc = "How orders are processed.", fast = "Fast", safe = "Safe" },
        category = { orders = "Orders" },
    },
}
```

`[""]` is the label of the group itself: `mode = { [""] = "Mode", desc = "..." }` gives `config.mode` and `config.mode.desc`.

Descriptions, choice labels, category headings and `[""]` need p_lib 1.2 (`requires = { p_lib = "^1.2" }`); older versions show the label only.

### Schema types

| Type | Options |
|---|---|
| `bool` | |
| `int`, `number` | `min`, `max` |
| `string` | `maxLength`, `minLength`, `pattern` (Lua pattern), `raw` (skip control-character cleaning) |
| `enum` | `values` |
| `list` | `of` (item schema), `maxItems`, `minItems`, `unique` |
| `map` | `keys` (key schema), `of` (value schema), `maxItems` |
| `struct` | `fields = { name = schema }` ; fields may have `default` or `optional = true` ; unknown fields are refused |
| `color` | `Color(r, g, b, a)` |
| `steamid` | SteamID or SteamID64, stored as SteamID64 |
| `vector` | `Vector` |

The same schemas validate network fields, web messages, item data and stored values: `PLib.Schema.Check(def, value)` returns `ok, normalized`.

## Player preferences

```lua
A.Prefs.Define("compact", { type = "bool", default = false, help = "My addon: compact list" })
A.Prefs.Define("volume", { type = "number", default = 0.8, min = 0, max = 1, help = "My addon: volume" })

if A.Prefs.Get("compact") then ... end
```

Preferences are client convars (`mad_compact`), saved by the game, validated by their schema, listed in the hub under "My preferences". `userinfo = true` lets the server read them (`ply:GetInfoNum`).

Players see your addon's name as a heading, then a label and a description for each preference, taken from your language files: `prefs.<key>`, `prefs.<key>.desc` and `prefs.<key>.<value>` for the choices of an `enum` (an empty value shows "Server default"). Without them, the hub falls back to `help`. Optional fields:

| Field | Effect |
|---|---|
| `widget = "percent"` | slider shown as a percentage (volumes, opacity) ; `step` sets the increment |
| `widget = "key"` | key picker: click, press a key; right click removes it |
| `widget = "language"` / `"theme"` | list of the available languages or themes, plus "Server default" |
| `order` | position in the group (lower first) |
| `visible = function() ... end` | shown only when it returns true (for example when a server setting allows it) |
| `hidden = true` | never listed (internal values such as a saved window position) |
| `advanced = true` | listed only with `developer 1` |

The technical convar name is not shown to players. These fields and phrases need p_lib 1.2; older versions ignore them.

## Permissions

```lua
A.Perm.Register("sell", "admin", "Sell items to other players")   -- default rank: user, admin or superadmin

if A.Perm.Has(ply, "sell") then ... end
```

* With an admin mod supporting CAMI, the privilege `my_addon.sell` is registered there and granted like any other.
* Without CAMI, the default rank applies, and `p_lib.permissionOverrides` changes it (`{ "my_addon.sell": "superadmin" }`).
* Unknown answers mean **no**. On the client, `PLib.Perm.Has(LocalPlayer(), name)` uses the privileges the server sent.
* Privileges in network definitions and commands are written short (`privilege = "sell"`) and prefixed for you.
