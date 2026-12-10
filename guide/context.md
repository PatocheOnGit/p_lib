---
url: https://patocheongit.github.io/p_lib/guide/context.md
description: >-
  The p_lib addon context in GLua: prefixed settings, network messages, storage
  tables, permissions, commands, translations and notifications for your Garry's
  Mod addon.
---

# The addon context

```lua
local A = PLib.Get("my_addon")
```

Call it at the top of every file of your addon. It returns the same table everywhere.

| Field | What it does | Realm |
|---|---|---|
| `A.id`, `A.name`, `A.version`, `A.prefix`, `A.manifest` | identity | both |
| `A.Log.Debug/Info/Warn/Error(fmt, ...)` | logs prefixed with the addon name | both |
| `A.L(key, args, lang)` | translated phrase of the addon namespace | both |
| `A.Phrases(code, table)` | add phrases at runtime | both |
| `A.Key(key)` | `"my_addon." .. key` | both |
| `A.Notify(recipients, key, args, kind)` | notification sent to players, translated on their side | server |
| `A.Notify(key, args, kind)` | local notification | client |
| `A.Config.*` | settings `my_addon.<key>` ([Settings](./settings)) | both |
| `A.Prefs.*` | player preferences `<prefix>_<key>` | both |
| `A.Perm.Register/Has/Name` | privileges `my_addon.<name>` | both |
| `A.Net.*` | network messages, requests and streams `<prefix>.<name>` ([Networking](./networking)) | both |
| `A.Storage.*` | tables `<prefix>_<name>` ([Storage](./storage)) | server |
| `A.Commands.Add/ChatAlias` | console and chat commands ([Commands](./commands)) | both |
| `A.OnPlayerReady(fn(ply))` | the client loaded its Lua and received settings and privileges | server |
| `A.Data` | key-value data (`data` pack) | server |
| `A.Http` | outgoing requests, rate limited per addon (`http` pack) | server |
| `A.Items` | item registration and inventories (`items` pack) | both |

Notification kinds: `PLib.NOTIFY_INFO`, `PLib.NOTIFY_SUCCESS`, `PLib.NOTIFY_WARNING`, `PLib.NOTIFY_ERROR`.

## Player ready

Sending a net message to a player who just spawned can arrive before their Lua is loaded. `A.OnPlayerReady` waits for the client handshake (Lua loaded, settings and privileges received): send your initial data there.

```lua
A.OnPlayerReady(function(ply)
    A.Net.Send("init", { money = getMoney(ply) }, ply)
end)
```

## Packs extend the context

Packs add their own fields (`A.Data`, `A.Http`, `A.Items`) through `PLib.Addons.Extend(fn(A, manifest))`. Your own library addon can do the same.
