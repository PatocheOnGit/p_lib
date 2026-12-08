---
description: "Toutes les commandes console de p_lib pour les serveurs Garry's Mod : état, temps de démarrage, réglages, export et import, tests, profilage, statistiques réseau."
---

# Commandes

Tapez-les dans la console (`p_lib <sub> ...`). Les commandes marquées **client** s'exécutent du côté du joueur ; les autres s'exécutent sur le serveur (tapée par un joueur, la ligne est transmise et vérifiée là-bas). `p_lib help` liste ce que vous pouvez utiliser.

| Commande | Privilège | S'exécute | Ce qu'elle fait |
|---|---|---|---|
| `p_lib status` | `p_lib.status` | serveur | Addons, versions et pilote de stockage |
| `p_lib report` | `p_lib.status` | serveur | Résumé à copier pour demander de l'aide (versions, plateforme, stockage, problèmes), aussi enregistré dans `data/p_lib/report.txt` ; ni adresse, ni mot de passe, ni nom du serveur |
| `p_lib boot [nombre]` | `p_lib.status` | là où elle est tapée | Temps de chargement de p_lib : phases et fichiers les plus lents |
| `p_lib version` | tout le monde | là où elle est tapée | Version de p_lib |
| `p_lib config [clé] [valeur]` | `<namespace>.config` du réglage | serveur | Lister ou modifier les réglages (valeur JSON) |
| `p_lib config_reset <clé>` | `<namespace>.config` du réglage | serveur | Remettre un réglage à sa valeur par défaut |
| `p_lib languages` | tout le monde | là où elle est tapée | Langues disponibles |
| `p_lib test [filtre] [où]` | `p_lib.dev` | serveur | Lancer les suites de tests en jeu |
| `p_lib palette` | tout le monde | client | Ouvrir la palette de commandes (liez une touche à p_lib palette) |
| `p_lib menu [page]` (chat `!plib`) | tout le monde | serveur | Ouvrir le menu de réglages |
| `p_lib profile [secondes]` | `p_lib.dev` | là où elle est tapée | Mesurer le temps passé dans chaque hook (serveur ou client) |
| `p_lib netstats` | `p_lib.dev` | serveur | Messages réseau envoyés, reçus et rejetés |
| `p_lib integrations` | `p_lib.status` | serveur | Intégrations avec les autres addons et gamemodes |
| `p_lib hosts` | `p_lib.status` | serveur | Hôtes que le serveur et les joueurs peuvent joindre (HTTP, images, par addon) et moteur HTTP |
| `p_lib config_export <namespace>` | `<namespace>.config` | serveur | Sauvegarder les réglages modifiés d'un espace de noms dans data/p_lib/exports/ |
| `p_lib config_import <namespace>` | `<namespace>.config` | serveur | Charger les réglages d'un espace de noms depuis data/p_lib/exports/ |

## Exemples

```
p_lib config                               lister les réglages modifiables
p_lib config p_lib.toastSeconds 8
p_lib config p_lib.httpHosts ["discord.com"]
p_lib config_reset p_lib.toastSeconds
p_lib test p_lib_lab client                lancer les suites client du Lab
p_lib boot 20                              les 20 fichiers les plus lents
p_lib profile 10                           coût des hooks sur 10 secondes
```

## Commandes des addons

Chaque addon a sa propre commande (`command` dans le manifeste, l'id de l'addon par défaut) : `my_addon help` liste ses sous-commandes. Le Lab utilise `p_lib_lab` (`p_lib_lab run`, `gallery`, `web`, `demo_*`, `bench_*`).
