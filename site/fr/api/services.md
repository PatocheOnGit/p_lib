---
description: "API des services de p_lib pour Garry's Mod : schémas, traductions, réglages, préférences, permissions, messages net, requêtes, flux, stockage, commandes, planificateur."
---

# Services

Toujours chargés. Dans un addon, utilisez les versions du contexte (`A.Config`, `A.Net`...) qui préfixent les noms pour vous.

## PLib.Schema

| Fonction | |
|---|---|
| `Check(def, value)` | `true, normalized` ou `false, reason` |
| `Validate(def, path)` | lève une erreur si `def` n'est pas un schéma valide |
| `Register(name, fn(def, value))` | nouveau type |
| `IsType(name)` | |

Types et options : voir [Réglages](/fr/guide/settings#schema-types).

## PLib.I18n

| Fonction | Realm | |
|---|---|---|
| `T(ns, key, args, lang)` | sh | traduit, formaté, pluriel choisi avec `args.n` |
| `Raw(ns, key, args, lang)` | sh | sans remplacement des marqueurs |
| `Add(code, phrases, ns)` | sh | ajoute des phrases |
| `Has(code, key)`, `Languages()` | sh | |
| `GetLanguage()`, `ServerLanguage()` | sh | langue utilisée par ce realm, langue du serveur |
| `PluralCategory(code, n)` | sh | `zero one two few many other` |

`PLib.L(key, args)` traduit les phrases de p_lib lui-même ; `A.L` celles de votre addon.

## PLib.Config

| Fonction | Realm | |
|---|---|---|
| `Define(key, def)` | sh | `def` = schéma + `category`, `default`, `replicated` |
| `Get(key)`, `Default(key)`, `IsDefault(key)` | sh | |
| `OnChanged(key, owner, fn(value, before))` | sh | |
| `Override(key, value)` | sh | valeur utilisée quand rien n'est sauvegardé |
| `Keys(namespace)`, `Namespaces()` | sh | |
| `Set(key, value, actor)`, `Reset(key, actor)` | sv | sauvegardé, journalisé, diffusé si répliqué ; renvoie `ok, reasonKey` |
| `CanEdit(actor, key)` | sv | privilège `<namespace>.config` |
| `Set(key, value)`, `Reset(key)`, `CanEdit(key)`, `RequestAll()` | cl | demandes au serveur |

Hook : `PLib.Config.OnChanged(key, value, before)`.

## PLib.Prefs

`Define(convar, def)` (schéma + `help`, `userinfo`), `Get(convar)`, `Set(convar, value)`, `OnChanged(convar, id, fn(value))` (client).

## PLib.Perm

| Fonction | Realm | |
|---|---|---|
| `Register(name, minAccess, description)` | sh | `minAccess` : `user`, `admin`, `superadmin` |
| `Has(ply, name)` | sh | `PLib.Console` a tout ; côté client, seulement pour `LocalPlayer()` |
| `CanTarget(actor, target)` | sh | immunité par rang |
| `UsesCAMI()` | sh | |
| `GrantedFor(ply)`, `PlayersWith(name)`, `Invalidate(ply)` | sv | |

Hook : `PLib.Perm.OnChanged(ply)`.

## PLib.Net

| Fonction | Realm | |
|---|---|---|
| `Register(name, { dir, fields, rate, privilege })` | sh | `dir` : `toServer` ou `toClient` |
| `Receive(name, fn)` | sh | serveur : `fn(ply, data)` ; client : `fn(data)` |
| `Send(name, data, recipients)` | sv | destinataires : un joueur, une liste, ou `nil` pour tout le monde |
| `SendToServer(name, data)` | cl | |
| `RegisterRequest(name, { fields, reply, rate, privilege, timeout })` | sh | |
| `Answer(name, fn(ply, data) → ok, result)` | sv | `false, "phrase.key"` refuse |
| `Request(name, data, cb(ok, result), timeout)`, `RequestAsync(name, data, timeout)` | cl | |
| `RegisterStream(name, { dir, maxBytes, privilege, json })` | sh | |
| `Stream(name, payload, recipients, onDone)` | sv | |
| `StreamToServer(name, payload, onDone)` | cl | |
| `ReceiveStream(name, fn)` | sh | |
| `RegisterCodec(name, { bits, write, read, check })` | sh | codec personnalisé |
| `AbuseCount(ply)` | sv | messages rejetés |

Codecs et options des champs : voir [Réseau](/fr/guide/networking#codecs). Hook : `PLib.Net.OnRejected(ply, name, reason)`.

## PLib.Sync et notifications

| API | Realm | |
|---|---|---|
| `PLib.Sync.IsReady(ply)`, `WhenReady(ply, fn)`, `ReadyPlayers()` | sv | poignée de main du client terminée |
| `PLib.Notify(recipients, ns, key, args, kind)` | sv | traduit sur chaque client |
| `PLib.Notify(ns, key, args, kind)` | cl | |
| `PLib.NOTIFY_INFO`, `NOTIFY_SUCCESS`, `NOTIFY_WARNING`, `NOTIFY_ERROR` | sh | types |

Hooks : `PLib.PlayerReady(ply)` (serveur), `PLib.Notify.Show(kind, text, ns, key, args)` (client, renvoyer `true` pour remplacer l'affichage).

## PLib.Storage (serveur)

| Fonction | Callback |
|---|---|
| `Define(name, { columns, indexes, unique, shared })` | |
| `Insert(name, row, cb)` | `cb(id)` |
| `Upsert(name, row, keyColumns, cb)` | |
| `Select(name, { where, order = { column, "asc"/"desc" }, limit, offset }, cb)` | `cb(rows)` |
| `First(name, where, cb)` | `cb(row)` |
| `Count(name, where, cb)` | `cb(n)` |
| `Update(name, where, values, cb)` | `cb(changedRows)` |
| `Delete(name, where, cb)` | `cb(deletedRows)` |
| `Batch(fn, ...)` | renvoie `ok, ...` de `fn`, écritures SQLite en une transaction |
| `OnReady(id, fn)` | stockage connecté |
| `EscapeLike(s)` | |

Chaque callback reçoit aussi une erreur en second argument quand quelque chose a échoué.

## PLib.Commands

`Root(command, ns)`, `Add(command, sub, spec)`, `ChatAlias(command, word)`, `Run(command, actor, tokens, source)`, `Parse(specs, tokens, actor)`, `FindPlayer(text, actor)`, `ParseChat(text)`. Spec et types d'arguments : voir [Commandes](/fr/guide/commands).

## PLib.Scheduler

```lua
PLib.Scheduler.Run("my_addon.scan", function(job)
    for i, ent in ipairs(ents.GetAll()) do
        check(ent)
        job:Check()                 -- cède la main quand le budget de l'image est dépensé
    end
    return "done"
end, { budget = 2, onDone = function(result) end, onError = function(err) end })

PLib.Scheduler.IsRunning("my_addon.scan")
PLib.Scheduler.Cancel("my_addon.scan")
local queueLog = PLib.Scheduler.Batch("my_addon.logs", 2, function(items) saveRows(items) end)
queueLog(row)                          -- éléments collectés pendant 2 s, puis traités ensemble
```

## PLib.Capabilities

`Provide(name, id, provider)` (`priority`, `detect()`, `Handles(subject)`, méthodes), `For(name, subject, method)`, `Get(name)`, `Has(name)`, `List(name)`, `Refresh()`. `PLib.Capability` = `For`. Voir [Intégrations](/fr/guide/integrations).

## PLib.Content (serveur)

`AddWorkshop(id, source)`, `DetectWorkshopId(probeFile)`, `Mount()` (fait au démarrage : l'item de p_lib, puis le `content` de chaque addon).
