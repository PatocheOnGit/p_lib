---
url: https://patocheongit.github.io/p_lib/guide/first-addon.md
description: >-
  Step-by-step tutorial: build your first Garry's Mod addon with p_lib, with a
  manifest, translations, a setting, a console command, a network request and a
  window.
---

# Your first addon

We build `greeter`: a setting, a translated message, a console command, a network request and a small window. About 60 lines.

## 1. Files

```
greeter/
├─ addon.json
├─ lua/p_lib_addons/greeter.lua
└─ lua/greeter/
   ├─ lang/en.lua
   ├─ lang/fr.lua
   ├─ sh_greeter.lua
   ├─ sv_greeter.lua
   └─ cl_greeter.lua
```

The prefix of a file decides where it runs: `sv_` on the server, `cl_` on clients (p_lib sends it), `sh_` on both. Language files are loaded automatically.

## 2. Manifest

```lua
-- lua/p_lib_addons/greeter.lua
return {
    id = "greeter",
    name = "Greeter",
    version = "1.0.0",
    prefix = "greet",                -- network messages greet.*, convars greet_*, tables greet_*
    requires = { p_lib = "^1.0" },
    uses = { "ui" },                 -- we want the native UI kit
    root = "greeter/",
    files = { "sh_greeter.lua", "sv_greeter.lua", "cl_greeter.lua" },
}
```

## 3. Translations

```lua
-- lua/greeter/lang/en.lua
return {
    welcome = "Welcome {name}, {n} players are online",
    stats = { one = "You have been greeted {n} time", other = "You have been greeted {n} times" },
    title = "Greeter",
    config = { message = "Show the welcome message" },
    commands = { stats = "Show how many times you were greeted" },
}
```

```lua
-- lua/greeter/lang/fr.lua
return {
    welcome = "Bienvenue {name}, {n} joueurs sont en ligne",
    stats = { one = "Tu as été accueilli {n} fois", other = "Tu as été accueilli {n} fois" },
    title = "Accueil",
    config = { message = "Afficher le message d'accueil" },
    commands = { stats = "Voir combien de fois tu as été accueilli" },
}
```

## 4. Shared code

```lua
-- lua/greeter/sh_greeter.lua
local A = PLib.Get("greeter")

A.Config.Define("message", { category = "general", type = "bool", default = true, replicated = true })
A.Perm.Register("use", "user", "Use the greeter")

A.Net.RegisterRequest("stats", {
    privilege = "use",
    rate = { 3, 1 },
    reply = { { "count", "u16" } },
})
```

## 5. Server

```lua
-- lua/greeter/sv_greeter.lua
local A = PLib.Get("greeter")

A.Storage.Define("visits", {
    columns = { { "steamid", "text", primary = true, size = 20 }, { "count", "integer", default = 0 } },
})

local counts = {}

A.OnPlayerReady(function(ply)
    local sid = ply:SteamID64()
    A.Storage.First("visits", { steamid = sid }, function(row)
        counts[sid] = (row and row.count or 0) + 1
        A.Storage.Upsert("visits", { steamid = sid, count = counts[sid] }, { "steamid" })
        if A.Config.Get("message") then
            A.Notify(ply, "welcome", { name = ply:Nick(), n = player.GetCount() }, PLib.NOTIFY_SUCCESS)
        end
    end)
end)

A.Net.Answer("stats", function(ply)
    return true, { count = counts[ply:SteamID64()] or 0 }
end)
```

The player only receives a key and arguments; the text is translated on their side, in their language.

## 6. Client

```lua
-- lua/greeter/cl_greeter.lua
local A = PLib.Get("greeter")
local UI = PLib.UI

local function open(count)
    local frame = UI.Frame(A.L("title"), { w = 0.25, h = 0.2, minW = 320, minH = 160 })
    UI.Label(frame:GetBody(), A.L("stats", { n = count }), "lg"):Dock(TOP)
    frame:Open()
end

A.Commands.Add("stats", {
    realm = "client",
    privilege = "use",
    help = "commands.stats",
    run = function()
        A.Net.RequestAsync("stats"):Then(function(reply) open(reply.count) end)
    end,
})
```

Type `greeter stats` in the console. The request is rate limited and checked against the `greeter.use` privilege before it reaches `Answer`.

## 7. What you got for free

* `greeter.message` appears in the settings hub (`p_lib menu`) for superadmins, with its translated label.
* `greeter help` lists the commands with their translated help.
* A player who floods `greet.stats` is cut off and counted (`p_lib netstats`).
* If p_lib is missing or too old, the addon does not load and the reason is printed.

## 8. Autocompletion in VS Code

With the Lua Language Server extension (`sumneko.lua`), add p_lib's definitions to your addon's `.luarc.json`:

```json
{ "workspace.library": ["path/to/p_lib/luals/library"] }
```

The `luals` folder is in the [repository](https://github.com/PatocheOnGit/p_lib/tree/main/luals). You get autocompletion, documentation and type checks for `PLib.*` and for the context `A.*`: `A.Confg` or `A.Config.Define(42, ...)` are underlined.

Continue with [Core concepts](./concepts), or read the [Lab](https://github.com/PatocheOnGit/p_lib/tree/main/p_lib_lab) for a complete addon.
