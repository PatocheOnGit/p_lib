---
description: "Réglages serveur, préférences joueur et permissions dans Garry's Mod avec p_lib : schémas, réplication, menu de réglages, privilèges CAMI, intégration aux mods admin."
---

# Réglages, préférences, permissions

## Réglages serveur

```lua
A.Config.Define("price", { category = "shop", type = "int", default = 50, min = 0, max = 100000, replicated = true })
A.Config.Define("currency", { category = "shop", type = "string", maxLength = 8, default = "$", replicated = true })
A.Config.Define("mode", { category = "shop", type = "enum", values = { "normal", "sale" }, default = "normal" })
A.Config.Define("banned", { category = "shop", type = "list", of = { type = "string", maxLength = 32 }, maxItems = 64, default = {} })
A.Config.Define("accent", { category = "look", type = "color", default = Color(79, 140, 255), replicated = true })

local price = A.Config.Get("price")
A.Config.OnChanged("price", "my_addon.cache", function(value, before) rebuildPrices() end)
```

- Le **serveur fait foi**. Les valeurs sont sauvegardées en base et survivent aux redémarrages.
- `replicated = true` envoie la valeur à tous les joueurs ; les autres réglages ne vont qu'aux joueurs autorisés à les modifier.
- `secret = true` (mots de passe, jetons, webhooks) : la valeur n'est jamais écrite dans les logs ni envoyée aux joueurs, et le menu permet seulement de la remplacer. Les réglages texte dont le nom contient `password`, `token`, `secret`, `webhook` ou `apikey` sont aussi masqués dans les logs.
- Chaque valeur passe par son schéma : une mauvaise valeur venue d'une commande, du menu ou d'un import est refusée.
- Priorité : valeur sauvegardée en base, puis `A.Config.Override(key, value)` dans votre code, puis la valeur par défaut.
- Les propriétaires de serveur modifient les réglages dans le menu (`p_lib menu`) ou avec `p_lib config my_addon.price 75`. Il faut le privilège `my_addon.config`.

Donnez un libellé à chaque réglage dans vos fichiers de langue sous `config.<key>` ; le menu l'affiche dans la langue du joueur. En option, affichés s'ils existent :

- `config.<key>.desc` : une description sous le libellé ;
- `config.<key>.<valeur>` : le libellé de chaque choix d'un réglage `enum` ;
- `config.category.<catégorie>` : le titre de chaque catégorie (le champ `category` du réglage, `general` par défaut).

```lua
-- lua/my_addon/lang/fr.lua
return {
    config = {
        mode = { [""] = "Mode", desc = "Comment les commandes sont traitées.", fast = "Rapide", safe = "Sûr" },
        category = { orders = "Commandes" },
    },
}
```

`[""]` est le libellé du groupe lui-même : `mode = { [""] = "Mode", desc = "..." }` donne `config.mode` et `config.mode.desc`.

Descriptions, libellés des choix, titres de catégories et `[""]` demandent p_lib 1.2 (`requires = { p_lib = "^1.2" }`) ; les versions précédentes n'affichent que le libellé.

### Types de schéma {#schema-types}

| Type | Options |
|---|---|
| `bool` | |
| `int`, `number` | `min`, `max` |
| `string` | `maxLength`, `minLength`, `pattern` (motif Lua), `raw` (sans nettoyage des caractères de contrôle) |
| `enum` | `values` |
| `list` | `of` (schéma des éléments), `maxItems`, `minItems`, `unique` |
| `map` | `keys` (schéma des clés), `of` (schéma des valeurs), `maxItems` |
| `struct` | `fields = { name = schema }` ; les champs peuvent avoir `default` ou `optional = true` ; les champs inconnus sont refusés |
| `color` | `Color(r, g, b, a)` |
| `steamid` | SteamID ou SteamID64, stocké en SteamID64 |
| `vector` | `Vector` |

Les mêmes schémas valident les champs réseau, les messages web, les données d'objets et les valeurs stockées : `PLib.Schema.Check(def, value)` renvoie `ok, normalized`.

## Préférences joueur

```lua
A.Prefs.Define("compact", { type = "bool", default = false, help = "My addon: compact list" })
A.Prefs.Define("volume", { type = "number", default = 0.8, min = 0, max = 1, help = "My addon: volume" })

if A.Prefs.Get("compact") then ... end
```

Les préférences sont des convars client (`mad_compact`), sauvegardées par le jeu, validées par leur schéma et listées dans le menu sous « Mes préférences ». `userinfo = true` permet au serveur de les lire (`ply:GetInfoNum`).

Les joueurs voient le nom de votre addon en titre, puis un libellé et une description pour chaque préférence, tirés de vos fichiers de langue : `prefs.<key>`, `prefs.<key>.desc` et `prefs.<key>.<valeur>` pour les choix d'un `enum` (une valeur vide affiche « Choix du serveur »). Sans eux, le menu reprend `help`. Champs optionnels :

| Champ | Effet |
|---|---|
| `widget = "percent"` | curseur affiché en pourcentage (volumes, opacité) ; `step` fixe le pas |
| `widget = "key"` | choix d'une touche : cliquer, appuyer sur une touche ; clic droit pour la retirer |
| `widget = "language"` / `"theme"` | liste des langues ou thèmes disponibles, plus « Choix du serveur » |
| `order` | position dans le groupe (les plus petits d'abord) |
| `visible = function() ... end` | affichée seulement si la fonction renvoie vrai (par exemple quand un réglage serveur le permet) |
| `hidden = true` | jamais listée (valeurs internes comme la position d'une fenêtre) |
| `advanced = true` | listée seulement avec `developer 1` |

Le nom technique de la convar n'est pas montré aux joueurs. Ces champs et phrases demandent p_lib 1.2 ; les versions précédentes les ignorent.

## Permissions

```lua
A.Perm.Register("sell", "admin", "Sell items to other players")   -- rang par défaut : user, admin ou superadmin

if A.Perm.Has(ply, "sell") then ... end
```

- Avec un mod admin compatible CAMI, le privilège `my_addon.sell` y est déclaré et s'accorde comme les autres.
- Sans CAMI, le rang par défaut s'applique, et `p_lib.permissionOverrides` le modifie (`{ "my_addon.sell": "superadmin" }`).
- Une réponse inconnue signifie **non**. Côté client, `PLib.Perm.Has(LocalPlayer(), name)` utilise les privilèges envoyés par le serveur.
- Dans les définitions réseau et les commandes, les privilèges s'écrivent en court (`privilege = "sell"`) et sont préfixés pour vous.
