---
url: https://patocheongit.github.io/p_lib/guide/commands.md
description: >-
  Console and chat commands for Garry's Mod addons with p_lib: typed arguments,
  player lookup, durations, privileges, translated help.
---

# Commands

Each addon gets one console command (the manifest's `command`, the id by default) with subcommands, typed arguments, privileges and translated help.

```lua
A.Commands.Add("give", {
    privilege = "admin",                  -- my_addon.admin
    help = "commands.give",               -- phrase key of the addon
    chat = { "give" },                    -- also !give / /give in chat
    args = {
        { "target", "player" },
        { "amount", "int", min = 1, max = 1000 },
        { "reason", "rest", max = 120, optional = true, default = "" },
    },
    run = function(ctx, args)
        giveMoney(args.target, args.amount)
        ctx:Reply("given", { name = args.target:Nick(), n = args.amount }, PLib.NOTIFY_SUCCESS)
    end,
})
```

```
my_addon give Bob 50 for the event
my_addon help
```

## Argument types

| Type | Accepts | Options |
|---|---|---|
| `player` | partial name, SteamID, SteamID64, `#userid`, `^` or `@me` (yourself) ; ambiguous names are refused | |
| `steamid` | SteamID or SteamID64 | |
| `int`, `number` | number | `min`, `max` |
| `string` | one word (or quoted), cleaned | `max` |
| `rest` | the rest of the line | `max` |
| `duration` | `30m`, `2h`, `1d`, `1h30m`, `perm` | `unit` (default unit for a bare number) |
| `bool` | `on/off`, `true/false`, `1/0`, `yes/no`, `oui/non` | |
| `enum` | one of `values` | `values` |

Every argument may be `optional = true` with a `default`.

## Context

`run(ctx, args)` receives:

* `ctx.actor`: the player, or `PLib.Console`;
* `ctx:Reply(key, args, kind)`: translated answer (notification for players, console line for the server);
* `ctx:Print(text)`: raw console line for the actor.

## Realms

By default commands run on the server: typed on a client, the line is forwarded and checked there. `realm = "client"` runs locally on the client (opening a window, for example); `realm = "shared"` runs where it is typed.

## Chat

`chat = { "word" }` adds `!word` and `/word` (prefixes in `p_lib.chatPrefixes`). `A.Commands.ChatAlias("shop")` makes `!shop <sub> ...` run the addon command. Chat commands can be turned off with `p_lib.chatCommands`.
