---
description: "p_lib est une bibliothèque Lua libre pour les addons Garry's Mod (GMod) : chargeur, réseau sécurisé, réglages, traductions, stockage, outils de gameplay, kits d'interface native et HTML."
---

# Qu'est-ce que p_lib

p_lib est une bibliothèque pour les addons Garry's Mod. Chaque addon finit par réécrire la même plomberie : charger ses fichiers dans le bon ordre, des messages réseau que les tricheurs ne peuvent pas détourner, des réglages sauvegardés et envoyés aux joueurs, des traductions, des permissions, une couche de base de données, des commandes console. p_lib fait tout ça une fois, testé, et donne à chaque addon un **contexte** prêt à l'emploi où tout est déjà préfixé par le nom de l'addon.

Au-dessus de cette plomberie, il apporte :

- une **boîte à outils** de fonctions pures (maths et courbes d'animation, vecteurs, géométrie, couleurs, formats, durées, structures de données, promesses, recherche floue, aléatoire reproductible, courbes de progression), testée hors du jeu ;
- des **outils de monde et de gameplay** : traces, requêtes spatiales, zones, état par joueur avec règles de visibilité, touches reconfigurables et maintien pour interagir, horloge synchronisée, textes et marqueurs 3D2D, trajectoires de caméra, effets ;
- un **kit d'interface native** (Derma) et un **kit d'interface HTML** (Preact sur le Chromium de GMod) qui partagent un thème, une échelle et des icônes ;
- des **packs** optionnels : objets et inventaires, intégrations avec les gamemodes et addons (DarkRP, Helix, véhicules, mods admin), bases d'armes et d'entités, écrans web sur les entités, requêtes HTTP sortantes.

## Le principe en une image

```
votre_addon/
├─ lua/p_lib_addons/votre_addon.lua   manifeste : fichiers, dépendances, modules utilisés
└─ lua/votre_addon/                   votre code, le préfixe du fichier décide du realm (sh_, sv_, cl_)
```

p_lib trouve chaque manifeste, trie les addons selon leurs dépendances, charge seulement les modules demandés, puis charge chaque addon avec son contexte :

```lua
local A = PLib.Get("votre_addon")

A.Config.Define("price", { type = "int", default = 50, min = 0, max = 10000, replicated = true })
A.Net.Register("buy", { dir = "toServer", privilege = "use", rate = { 3, 1 }, fields = { { "item", "str", 32 } } })
A.Commands.Add("give", { privilege = "admin", args = { { "target", "player" } }, run = function(ctx, args) ... end })
print(A.L("shop.title"))
```

## L'addon modèle

Le dépôt contient **p_lib Lab**, un addon qui utilise chaque partie de la bibliothèque, lance toutes les suites de tests en jeu et montre chaque composant. En cas de doute, regardez comment le lab s'y prend : [`p_lib_lab/`](https://github.com/PatocheOnGit/p_lib/tree/main/p_lib_lab). Il est aussi [sur le Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3851393586).

::: info Pas le même PLib
p_lib de PatocheOnGit n'a aucun lien avec [PLib de Pika Software](https://github.com/Pika-Software/plib), une bibliothèque Garry's Mod plus ancienne, archivée en 2023.
:::

## Ensuite

- Vous gérez un serveur : [Installation](./install).
- Vous écrivez un addon : [Votre premier addon](./first-addon), puis [Concepts de base](./concepts).
- Vous cherchez une fonction : [Référence de l'API](/fr/api/).
