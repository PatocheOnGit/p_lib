---
description: "Commandes console et chat pour les addons Garry's Mod avec p_lib : arguments typés, recherche de joueur, durées, privilèges, aide traduite."
---

# Commandes

Chaque addon reçoit une commande console (le `command` du manifeste, l'id par défaut) avec des sous-commandes, des arguments typés, des privilèges et une aide traduite.

```lua
A.Commands.Add("give", {
    privilege = "admin",                  -- my_addon.admin
    help = "commands.give",               -- clé de phrase de l'addon
    chat = { "give" },                    -- aussi !give / /give dans le chat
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
my_addon give Bob 50 pour l'événement
my_addon help
```

## Types d'arguments

| Type | Accepte | Options |
|---|---|---|
| `player` | nom partiel, SteamID, SteamID64, `#userid`, `^` ou `@me` (vous-même) ; les noms ambigus sont refusés | |
| `steamid` | SteamID ou SteamID64 | |
| `int`, `number` | nombre | `min`, `max` |
| `string` | un mot (ou entre guillemets), nettoyé | `max` |
| `rest` | le reste de la ligne | `max` |
| `duration` | `30m`, `2h`, `1d`, `1h30m`, `perm` | `unit` (unité par défaut pour un nombre seul) |
| `bool` | `on/off`, `true/false`, `1/0`, `yes/no`, `oui/non` | |
| `enum` | une des `values` | `values` |

Chaque argument peut être `optional = true` avec un `default`.

## Contexte

`run(ctx, args)` reçoit :

- `ctx.actor` : le joueur, ou `PLib.Console` ;
- `ctx:Reply(key, args, kind)` : réponse traduite (notification pour les joueurs, ligne de console pour le serveur) ;
- `ctx:Print(text)` : ligne de console brute pour l'auteur.

## Realms

Par défaut, les commandes s'exécutent sur le serveur : tapée sur un client, la ligne est transmise et vérifiée là-bas. `realm = "client"` s'exécute localement sur le client (pour ouvrir une fenêtre, par exemple) ; `realm = "shared"` s'exécute là où elle est tapée.

## Chat

`chat = { "word" }` ajoute `!word` et `/word` (préfixes dans `p_lib.chatPrefixes`). `A.Commands.ChatAlias("shop")` fait que `!shop <sub> ...` lance la commande de l'addon. Les commandes de chat se désactivent avec `p_lib.chatCommands`.
