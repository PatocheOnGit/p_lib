---
description: "Packs optionnels de p_lib pour Garry's Mod : objets et inventaires, intégrations DarkRP et véhicules, bases d'armes et d'entités, écrans sur les entités, HTTP."
---

# Packs

Les packs sont des parties optionnelles de p_lib, chargées seulement quand un addon les liste dans `uses`.

| Pack | Ce qu'il apporte | Page |
|---|---|---|
| `items` | registre d'objets, inventaires avec piles et poids, sauvegardés, synchronisés avec leur seul propriétaire | [Objets](./items) |
| `integrations` | une seule API pour DarkRP, Helix, NutScript, TTT, CPPI, les addons de véhicules et les mods admin | [Intégrations](./integrations) |
| `bases` | une base d'arme et une base d'entité avec variables synchronisées, délais prédits, règles d'utilisation | [Bases](./bases) |
| `screens` | une application web dessinée sur une entité, utilisée avec le viseur et E | [Écrans](./screens) |
| `http` | requêtes sortantes depuis le serveur (liste d'hôtes autorisés), téléchargement d'images pour les joueurs | [HTTP](./http) |
| `data` | données clé-valeur par addon et par joueur, fichiers JSON sûrs, export des réglages | [Stockage et données](./storage#key-value-data-data-pack) |

```lua
uses = { "ui", "items", "integrations" }
```
