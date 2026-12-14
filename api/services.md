---
url: https://patocheongit.github.io/p_lib/api/services.md
description: >-
  p_lib services API for Garry's Mod: schemas, translations, settings,
  preferences, permissions, net messages, requests, streams, storage, commands,
  scheduler.
---

# Services

Always loaded. In an addon, use the context versions (`A.Config`, `A.Net`...) which prefix names for you.

## PLib.Schema

| Function | |
|---|---|
| `Check(def, value)` | `true, normalized` or `false, reason` |
| `Validate(def, path)` | raises an error if `def` is not a valid schema |
| `Register(name, fn(def, value))` | new type |
| `IsType(name)` | |

Types and options: see [Settings](/guide/settings#schema-types).

## PLib.I18n

| Function | Realm | |
|---|---|---|
| `T(ns, key, args, lang)` | sh | translated, formatted, plural chosen with `args.n` |
| `Raw(ns, key, args, lang)` | sh | without placeholder replacement |
| `Add(code, phrases, ns)` | sh | add phrases |
| `Has(code, key)`, `Languages()` | sh | |
| `GetLanguage()`, `ServerLanguage()` | sh | language used by this realm, server language |
| `PluralCategory(code, n)` | sh | `zero one two few many other` |

`PLib.L(key, args)` translates p_lib's own phrases; `A.L` your addon's.

## PLib.Config

| Function | Realm | |
|---|---|---|
| `Define(key, def)` | sh | `def` = schema + `category`, `default`, `replicated` |
| `Get(key)`, `Default(key)`, `IsDefault(key)` | sh | |
| `OnChanged(key, owner, fn(value, before))` | sh | |
| `Override(key, value)` | sh | value used when nothing is saved |
| `Keys(namespace)`, `Namespaces()` | sh | |
| `Set(key, value, actor)`, `Reset(key, actor)` | sv | saved, logged, broadcast if replicated ; returns `ok, reasonKey` |
| `CanEdit(actor, key)` | sv | `<namespace>.config` privilege |
| `Set(key, value)`, `Reset(key)`, `CanEdit(key)`, `RequestAll()` | cl | requests to the server |

Hook: `PLib.Config.OnChanged(key, value, before)`.

## PLib.Prefs

`Define(convar, def)` (schema + `help`, `userinfo`), `Get(convar)`, `Set(convar, value)`, `OnChanged(convar, id, fn(value))` (client).

## PLib.Perm

| Function | Realm | |
|---|---|---|
| `Register(name, minAccess, description)` | sh | `minAccess`: `user`, `admin`, `superadmin` |
| `Has(ply, name)` | sh | `PLib.Console` has everything ; on clients only for `LocalPlayer()` |
| `CanTarget(actor, target)` | sh | immunity by rank |
| `UsesCAMI()` | sh | |
| `GrantedFor(ply)`, `PlayersWith(name)`, `Invalidate(ply)` | sv | |

Hook: `PLib.Perm.OnChanged(ply)`.

## PLib.Net

| Function | Realm | |
|---|---|---|
| `Register(name, { dir, fields, rate, privilege })` | sh | `dir`: `toServer` or `toClient` |
| `Receive(name, fn)` | sh | server: `fn(ply, data)` ; client: `fn(data)` |
| `Send(name, data, recipients)` | sv | recipients: player, list, or `nil` for everyone |
| `SendToServer(name, data)` | cl | |
| `RegisterRequest(name, { fields, reply, rate, privilege, timeout })` | sh | |
| `Answer(name, fn(ply, data) → ok, result)` | sv | `false, "phrase.key"` refuses |
| `Request(name, data, cb(ok, result), timeout)`, `RequestAsync(name, data, timeout)` | cl | |
| `RegisterStream(name, { dir, maxBytes, privilege, json })` | sh | |
| `Stream(name, payload, recipients, onDone)` | sv | |
| `StreamToServer(name, payload, onDone)` | cl | |
| `ReceiveStream(name, fn)` | sh | |
| `RegisterCodec(name, { bits, write, read, check })` | sh | custom codec |
| `AbuseCount(ply)` | sv | rejected messages |

Codecs and field options: see [Networking](/guide/networking#codecs). Hook: `PLib.Net.OnRejected(ply, name, reason)`.

## PLib.Sync and notifications

| API | Realm | |
|---|---|---|
| `PLib.Sync.IsReady(ply)`, `WhenReady(ply, fn)`, `ReadyPlayers()` | sv | client handshake done |
| `PLib.Notify(recipients, ns, key, args, kind)` | sv | translated on each client |
| `PLib.Notify(ns, key, args, kind)` | cl | |
| `PLib.NOTIFY_INFO`, `NOTIFY_SUCCESS`, `NOTIFY_WARNING`, `NOTIFY_ERROR` | sh | kinds |

Hooks: `PLib.PlayerReady(ply)` (server), `PLib.Notify.Show(kind, text, ns, key, args)` (client, return `true` to replace the display).

## PLib.Storage (server)

| Function | Callback |
|---|---|
| `Define(name, { columns, indexes, unique, shared })` | |
| `Insert(name, row, cb)` | `cb(id)` |
| `Upsert(name, row, keyColumns, cb)` | |
| `Select(name, { where, order = { column, "asc"/"desc" }, limit, offset }, cb)` | `cb(rows)` |
| `First(name, where, cb)` | `cb(row)` |
| `Count(name, where, cb)` | `cb(n)` |
| `Update(name, where, values, cb)` | `cb(changedRows)` |
| `Delete(name, where, cb)` | `cb(deletedRows)` |
| `Batch(fn, ...)` | returns `ok, ...` of `fn`, SQLite writes in one transaction |
| `OnReady(id, fn)` | storage connected |
| `EscapeLike(s)` | |

Every callback also receives an error as second argument when something failed.

## PLib.Commands

`Root(command, ns)`, `Add(command, sub, spec)`, `ChatAlias(command, word)`, `Run(command, actor, tokens, source)`, `Parse(specs, tokens, actor)`, `FindPlayer(text, actor)`, `ParseChat(text)`. Spec and argument types: see [Commands](/guide/commands).

## PLib.Scheduler

```lua
PLib.Scheduler.Run("my_addon.scan", function(job)
    for i, ent in ipairs(ents.GetAll()) do
        check(ent)
        job:Check()                 -- yields when the frame budget is spent
    end
    return "done"
end, { budget = 2, onDone = function(result) end, onError = function(err) end })

PLib.Scheduler.IsRunning("my_addon.scan")
PLib.Scheduler.Cancel("my_addon.scan")
local queueLog = PLib.Scheduler.Batch("my_addon.logs", 2, function(items) saveRows(items) end)
queueLog(row)                          -- items collected for 2 s, then flushed together
```

## PLib.Capabilities

`Provide(name, id, provider)` (`priority`, `detect()`, `Handles(subject)`, methods), `For(name, subject, method)`, `Get(name)`, `Has(name)`, `List(name)`, `Refresh()`. `PLib.Capability` = `For`. See [Integrations](/guide/integrations).

## PLib.Content (server)

`AddWorkshop(id, source)`, `DetectWorkshopId(probeFile)`, `Mount()` (done at startup: p_lib's item, then each addon's `content`).
