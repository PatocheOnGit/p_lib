---
description: "Exemples complets d'addons Garry's Mod construits avec p_lib : hello world, boutique web avec inventaire, HUD de zone de capture, logs Discord, économie personnalisée, écran interactif."
---

# Exemples

De petits addons complets, chacun montrant une façon d'utiliser p_lib. Ils suivent la structure de [Votre premier addon](/fr/guide/first-addon) : un manifeste dans `lua/p_lib_addons/`, le code dans `lua/<id>/`, les phrases dans `lua/<id>/lang/`.

| Exemple | Montre |
|---|---|
| [Hello world](./hello) | le plus petit addon : manifeste, phrase, commande |
| [Boutique web avec inventaire](./shop) | objets, capacité `economy`, une requête validée, une application web et son repli natif |
| [Zone avec un HUD](./zone-hud) | zones, état visible par le propriétaire, un HUD natif dessiné seulement quand il le faut |
| [Logs Discord](./discord) | HTTP depuis le serveur avec liste d'hôtes, un réglage pour le webhook, messages groupés |
| [Économie personnalisée](./economy) | votre propre fournisseur de capacité, utilisé par tous les addons p_lib |
| [Écran interactif](./screen) | une entité sur la base d'entité avec un écran web et un compteur côté serveur |

Le [p_lib Lab](https://github.com/PatocheOnGit/p_lib/tree/main/p_lib_lab) est le grand exemple : chaque module, chaque composant, chaque test.
