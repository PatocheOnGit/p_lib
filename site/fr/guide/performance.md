---
description: "Performances de p_lib dans Garry's Mod : aucun hook au repos, fonctions sans allocation, réseau groupé, listes virtualisées, builds de release chargés en 65 ms."
---

# Performances

## Ce que fait p_lib

- **Aucun hook au repos.** Zones, animations, notifications, écrans, état de proximité et mises à jour web n'ajoutent leurs hooks `Think` ou de dessin que lorsqu'ils ont du travail, et les retirent ensuite.
- **Fonctions sans allocation** pour les chemins chauds : `PLib.Vec` modifie sur place, `UI.Shapes` réutilise ses tampons, `PLib.DS.Pool` recycle les objets, les couleurs acceptent une table de sortie.
- **Réseau groupé** : l'état des joueurs part toutes les 50 ms en un seul message par joueur ; les mises à jour web en un seul appel par image.
- **Listes virtualisées** : les tableaux natifs et web ne dessinent que les lignes visibles (20 000 lignes restent fluides).
- **Planificateur** : `PLib.Scheduler.Run(id, fn, { budget = 2 })` étale un long travail sur plusieurs images (`job:Check()` cède la main une fois le budget en millisecondes dépensé).
- **Builds de release** : chaque addon tient en quelques fichiers. 65 ms pour charger p_lib et son Lab sur un serveur, au lieu de 500 ms.

## Mesurer

| Commande | Affiche |
|---|---|
| `p_lib boot [n]` | temps de chargement par phase et les n fichiers les plus lents (console serveur ou client) |
| `p_lib profile [secondes]` | temps passé dans chaque hook |
| `p_lib netstats` | messages et octets envoyés, reçus et rejetés |
| `p_lib_lab bench_*` | mesures du Lab (vues web, formes, boîte à outils) |

## Mesuré sur un vrai serveur

| Mesure | Résultat |
|---|---|
| Ouverture d'une vue web | 91 ms pour une nouvelle page, 8,6 ms depuis le pool (`p_lib.webPool`) |
| Aller-retour Lua ↔ page | environ 5 ms |
| Page plein écran animée en 4K | environ 20 ms par image : à éviter |
| Taille maximale d'une page | 1400 Ko |
| Chargement serveur, build de release | 65 ms |
