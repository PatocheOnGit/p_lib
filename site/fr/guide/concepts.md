---
description: "Comment p_lib fonctionne dans Garry's Mod : manifestes au lieu des autoruns, ordre de chargement, realms selon le préfixe des fichiers, contextes préfixés, modules, packs et builds de release."
---

# Concepts de base

## p_lib charge les addons

Garry's Mod exécute les fichiers de `lua/autorun/` dans un ordre que vous ne contrôlez pas : un addon peut donc démarrer avant la bibliothèque dont il a besoin. p_lib supprime le problème : un addon n'a **aucun autorun de chargement**, seulement un manifeste dans `lua/p_lib_addons/`. Au démarrage, p_lib :

1. charge son noyau et ses services ;
2. lit chaque manifeste, le valide et vérifie les plages de versions ;
3. trie les addons selon leurs dépendances (`requires`, `after`) ; un cycle ne désactive que les addons concernés ;
4. charge les modules optionnels demandés par au moins un addon dans `uses` ;
5. charge chaque addon : ses fichiers de langue, puis ses `files` dans l'ordre, puis les dossiers `dropins` remplis par d'autres addons.

Un addon qui échoue est isolé : l'erreur est affichée, les addons qui en dépendent sont ignorés, les autres se chargent normalement. `p_lib status` montre l'état de chaque addon et la raison de chaque échec ; les superadmins sont prévenus en jeu.

## Le realm vient du nom du fichier

| Préfixe | S'exécute sur | Envoyé aux clients |
|---|---|---|
| `sv_` | serveur | non |
| `cl_` | client | oui |
| `sh_` (ou sans préfixe) | les deux | oui |

`tests/*` ou `lang/*` dans `files` charge un dossier entier par ordre alphabétique.

## Le contexte

`PLib.Get(id)` renvoie le contexte de l'addon. Tout y est déjà préfixé :

| Vous écrivez | Cela devient |
|---|---|
| `A.Config.Define("price", ...)` | réglage `my_addon.price` |
| `A.Net.Register("buy", ...)` | message réseau `mad.buy` (préfixe `mad`) |
| `A.Prefs.Define("compact", ...)` | convar client `mad_compact` |
| `A.Storage.Define("orders", ...)` | table `mad_orders` |
| `A.Perm.Register("sell", ...)` | privilège `my_addon.sell` |
| `A.L("shop.title")` | phrase `my_addon.shop.title` dans la langue du joueur |

Deux addons ne peuvent jamais entrer en collision, et vous n'oubliez jamais un préfixe. Voir [Le contexte d'addon](./context).

## Modules et packs {#modules-and-packs}

Le noyau, les services et la boîte à outils sont toujours chargés. Le reste n'est chargé que si un addon le liste dans `uses` :

| Nom | Contenu |
|---|---|
| `dev` | suites de tests et benchmarks |
| `ui` | kit d'interface native |
| `web` | kit d'interface HTML |
| `world` | traces, zones, état des joueurs, entrées, horloge, chat, audio, 3D2D, caméra, effets |
| `integrations` | adaptateurs de gamemodes et d'addons derrière des capacités |
| `http` | requêtes sortantes (serveur) et téléchargement d'images (client) |
| `data` | stockage clé-valeur, fichiers JSON sûrs, export des réglages |
| `items` | registre d'objets et inventaires |
| `bases` | bases d'armes et d'entités |
| `screens` | applications web dessinées sur les entités (charge `web`) |

## Le serveur décide

Les clients n'envoient que des intentions. Chaque message d'un client est décodé avec un schéma fixe, sa taille est vérifiée, sa fréquence limitée et son privilège contrôlé avant que votre code ne s'exécute ; votre code vérifie quand même les faits (le joueur a-t-il l'argent, l'entité est-elle proche). Les pages web suivent la même règle : un bouton dans une page envoie une requête, un gestionnaire Lua la valide, et le serveur décide. Voir [Règles de sécurité](./security).

## Builds de release

Une copie de développement garde un fichier par module, ce qui est pratique pour travailler. Un build de release regroupe le Lua d'un addon en quelques fichiers : le serveur charge p_lib et le Lab en 65 ms environ au lieu de 500 ms, car Garry's Mod paie un coût fixe pour chaque fichier envoyé et compilé. Installer une release et une copie de développement ensemble est signalé.
