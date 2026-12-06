---
description: "API du noyau de p_lib en GLua : outils UTF-8, journaux, versions sémantiques, émetteurs d'événements, limites de fréquence, chargeur d'addons et mesures de temps."
---

# Noyau

## PLib.Util

| Fonction | Renvoie |
|---|---|
| `IsUtf8(s)` | `true` si `s` est de l'UTF-8 valide |
| `Utf8Length(s)` | nombre de caractères, `nil` si invalide |
| `Utf8Truncate(s, maxChars)` | `s` coupé à `maxChars` caractères sans casser un caractère |
| `Trim(s)` | `s` sans espaces au début et à la fin |
| `Sanitize(s, maxChars)` | texte nettoyé (contrôle, bidi, largeur nulle, BOM retirés), `nil` si UTF-8 invalide |
| `Format(template, args)` | marqueurs `"{name}"` remplacés |
| `IsList(t)` | `t` est une séquence `1..n` |
| `Copy(value)` | copie profonde |
| `Equal(a, b)` | égalité profonde |
| `SortedKeys(t)`, `Count(t)` | |
| `GlobToPattern(glob)`, `MatchAny(value, globs)`, `EscapePattern(s)` | aides pour les globs |
| `Identity(subject)` | `steamid, name` d'un joueur ou de la console |
| `Date(timestamp)` | `YYYY-MM-DD HH:MM:SS` |
| `IsSteamID64(text)`, `ToSteamID64(text)` | |
| `Platform()`, `BinaryModule(name)` | `win32 win64 linux linux64 osx64` ; nom du fichier que `require(name)` cherche dans `lua/bin` |
| `SplitArgs(text)` | mots, guillemets respectés |
| `Protect(label, fn, ...)` | exécute `fn` avec `xpcall`, journalise les erreurs ; renvoie `ok, ...` |
| `RunHook(event, ...)` | `hook.Run` protégé |

## Journaux

```lua
local Log = PLib.Logger("My addon")   -- A.Log dans un contexte
Log.Info("loaded %d items", n)
Log.Debug("details")                  -- affiché avec p_lib_debug 1 (serveur) / p_lib_debug_cl 1 (client)
```

`PLib.Log` est le journal de p_lib lui-même ; `PLib.DebugEnabled()` indique si les journaux de débogage sont actifs.

## PLib.Version

| Fonction | |
|---|---|
| `Parse(text)` | `{ major, minor, patch }` ou `nil` |
| `Compare(a, b)` | `-1`, `0`, `1` |
| `Satisfies(version, range)` | plages `^1.2`, `~1.2.0`, `>=1.2`, `1.2.3`, `*` |

## PLib.Events

```lua
local events = PLib.Events.New()
events:On("change", owner, fn)    -- owner : un id texte, ou un panneau/une entité (retiré automatiquement quand invalide)
events:Emit("change", a, b)       -- owner texte : fn(a, b) ; owner objet : fn(owner, a, b)
events:Off("change", owner)
events:Has("change")
```

`PLib.On/Off/Emit` utilisent un émetteur global.

## PLib.RateLimit

```lua
local limit = PLib.RateLimit.New(5, 1)   -- 5 jetons, rechargés à 1 par seconde
local ok, wait = limit:Take(ply, cost)   -- wait : secondes avant d'avoir assez de jetons
limit:Reset(ply)
```

## Addons et chargeur

| API | |
|---|---|
| `PLib.Get(id)` | contexte d'un addon chargé |
| `PLib.Addons.Status()` | `{ id, version, state, ms, reason }` par addon |
| `PLib.Addons.Extend(fn(A, manifest))` | ajoute des champs à chaque contexte créé après cet appel |
| `PLib.Addons.Problem(id, text)` | signale un problème (console, superadmins, `p_lib status`) |
| `PLib.Addons.problems` | liste de `{ id, text }` |
| `PLib.LoadedModules` | ensemble des modules et packs chargés |
| `PLib.Loader.timings` | `{ total, phases = { { name, ms } }, files = { { path, ms } } }` |
| `PLib.Build` | `"dev"`, ou l'id de build d'une release |
| `PLib.Ready` | `true` une fois le chargement terminé ; hook `PLib.Ready` |
| `PLib.VERSION` | `"1.1.0"` |
