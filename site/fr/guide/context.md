---
description: "Le contexte d'addon de p_lib en GLua : réglages, messages réseau, tables de stockage, permissions, commandes, traductions et notifications préfixés pour votre addon Garry's Mod."
---

# Le contexte d'addon

```lua
local A = PLib.Get("my_addon")
```

Appelez-le en haut de chaque fichier de votre addon. Il renvoie la même table partout.

| Champ | Ce qu'il fait | Realm |
|---|---|---|
| `A.id`, `A.name`, `A.version`, `A.prefix`, `A.manifest` | identité | les deux |
| `A.Log.Debug/Info/Warn/Error(fmt, ...)` | journaux préfixés par le nom de l'addon | les deux |
| `A.L(key, args, lang)` | phrase traduite de l'espace de noms de l'addon | les deux |
| `A.Phrases(code, table)` | ajouter des phrases à l'exécution | les deux |
| `A.Key(key)` | `"my_addon." .. key` | les deux |
| `A.Notify(recipients, key, args, kind)` | notification envoyée aux joueurs, traduite de leur côté | serveur |
| `A.Notify(key, args, kind)` | notification locale | client |
| `A.Config.*` | réglages `my_addon.<key>` ([Réglages](./settings)) | les deux |
| `A.Prefs.*` | préférences joueur `<prefix>_<key>` | les deux |
| `A.Perm.Register/Has/Name` | privilèges `my_addon.<name>` | les deux |
| `A.Net.*` | messages réseau, requêtes et flux `<prefix>.<name>` ([Réseau](./networking)) | les deux |
| `A.Storage.*` | tables `<prefix>_<name>` ([Stockage](./storage)) | serveur |
| `A.Commands.Add/ChatAlias` | commandes console et chat ([Commandes](./commands)) | les deux |
| `A.OnPlayerReady(fn(ply))` | le client a chargé son Lua et reçu réglages et privilèges | serveur |
| `A.Data` | données clé-valeur (pack `data`) | serveur |
| `A.Http` | requêtes sortantes, limitées par addon (pack `http`) | serveur |
| `A.Items` | enregistrement d'objets et inventaires (pack `items`) | les deux |

Types de notification : `PLib.NOTIFY_INFO`, `PLib.NOTIFY_SUCCESS`, `PLib.NOTIFY_WARNING`, `PLib.NOTIFY_ERROR`.

## Joueur prêt

Un message net envoyé à un joueur qui vient d'apparaître peut arriver avant que son Lua soit chargé. `A.OnPlayerReady` attend la poignée de main du client (Lua chargé, réglages et privilèges reçus) : envoyez-y vos données initiales.

```lua
A.OnPlayerReady(function(ply)
    A.Net.Send("init", { money = getMoney(ply) }, ply)
end)
```

## Les packs enrichissent le contexte

Les packs ajoutent leurs propres champs (`A.Data`, `A.Http`, `A.Items`) via `PLib.Addons.Extend(fn(A, manifest))`. Votre propre addon de bibliothèque peut faire de même.
