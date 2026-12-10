---
url: https://patocheongit.github.io/p_lib/api/kernel.md
description: >-
  p_lib kernel API for GLua: UTF-8 utilities, logs, semantic versions, event
  emitters, rate limits, addon loader and timings.
---

# Kernel

## PLib.Util

| Function | Returns |
|---|---|
| `IsUtf8(s)` | `true` if `s` is valid UTF-8 |
| `Utf8Length(s)` | number of characters, `nil` if invalid |
| `Utf8Truncate(s, maxChars)` | `s` cut to `maxChars` characters without breaking a character |
| `Trim(s)` | `s` without leading and trailing spaces |
| `Sanitize(s, maxChars)` | cleaned text (control, bidi, zero-width, BOM removed), `nil` if invalid UTF-8 |
| `Format(template, args)` | `"{name}"` placeholders replaced |
| `IsList(t)` | `t` is a sequence `1..n` |
| `Copy(value)` | deep copy |
| `Equal(a, b)` | deep equality |
| `SortedKeys(t)`, `Count(t)` | |
| `GlobToPattern(glob)`, `MatchAny(value, globs)`, `EscapePattern(s)` | glob helpers |
| `Identity(subject)` | `steamid, name` of a player or the console |
| `Date(timestamp)` | `YYYY-MM-DD HH:MM:SS` |
| `IsSteamID64(text)`, `ToSteamID64(text)` | |
| `Platform()`, `BinaryModule(name)` | `win32 win64 linux linux64 osx64` ; file name `require(name)` looks for in `lua/bin` |
| `SplitArgs(text)` | words, quotes respected |
| `Protect(label, fn, ...)` | runs `fn` with `xpcall`, logs errors ; returns `ok, ...` |
| `RunHook(event, ...)` | `hook.Run` protected |

## Logs

```lua
local Log = PLib.Logger("My addon")   -- A.Log in a context
Log.Info("loaded %d items", n)
Log.Debug("details")                  -- shown with p_lib_debug 1 (server) / p_lib_debug_cl 1 (client)
```

`PLib.Log` is p_lib's own logger; `PLib.DebugEnabled()` tells if debug logs are on.

## PLib.Version

| Function | |
|---|---|
| `Parse(text)` | `{ major, minor, patch }` or `nil` |
| `Compare(a, b)` | `-1`, `0`, `1` |
| `Satisfies(version, range)` | ranges `^1.2`, `~1.2.0`, `>=1.2`, `1.2.3`, `*` |

## PLib.Events

```lua
local events = PLib.Events.New()
events:On("change", owner, fn)    -- owner: a string id, or a panel/entity (removed automatically when invalid)
events:Emit("change", a, b)       -- string owner: fn(a, b) ; object owner: fn(owner, a, b)
events:Off("change", owner)
events:Has("change")
```

`PLib.On/Off/Emit` use a global emitter.

## PLib.RateLimit

```lua
local limit = PLib.RateLimit.New(5, 1)   -- 5 tokens, refilled at 1 per second
local ok, wait = limit:Take(ply, cost)   -- wait: seconds until enough tokens
limit:Reset(ply)
```

## Addons and loader

| API | |
|---|---|
| `PLib.Get(id)` | context of a loaded addon |
| `PLib.Addons.Status()` | `{ id, version, state, ms, reason }` per addon |
| `PLib.Addons.Extend(fn(A, manifest))` | add fields to every context created after this call |
| `PLib.Addons.Problem(id, text)` | report a problem (console, superadmins, `p_lib status`) |
| `PLib.Addons.problems` | list of `{ id, text }` |
| `PLib.LoadedModules` | set of loaded modules and packs |
| `PLib.Loader.timings` | `{ total, phases = { { name, ms } }, files = { { path, ms } } }` |
| `PLib.Build` | `"dev"`, or the build id of a release |
| `PLib.Ready` | `true` once loading finished ; hook `PLib.Ready` |
| `PLib.VERSION` | `"1.2.2"` |
