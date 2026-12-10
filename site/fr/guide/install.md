---
description: "Installer p_lib sur un serveur Garry's Mod : item Workshop, commandes, permissions avec les mods admin CAMI, stockage SQLite ou MySQL, menu de réglages."
---

# Installation (serveurs)

p_lib ne fait rien tout seul : vous l'installez parce qu'un addon en a besoin.

## Sur un serveur

1. Ajoutez l'[item Workshop **p_lib**](https://steamcommunity.com/sharedfiles/filedetails/?id=3851389983) à la collection de votre serveur (ou copiez le dossier `p_lib` dans `garrysmod/addons/`).
2. Ajoutez de la même façon les addons construits sur p_lib.
3. Redémarrez le serveur. La console affiche :

```
[p_lib] v1.2.2 loaded in 65.0 ms (1 addon)
```

p_lib envoie son propre item Workshop aux joueurs (polices et icônes) avec `resource.AddWorkshop`. Installé depuis le Workshop, il trouve seul l'identifiant de son item ; avec une copie locale, donnez-le-lui : `p_lib config p_lib.workshopId "123456789"`.

::: warning Une seule copie
N'installez pas p_lib deux fois (item Workshop et dossier, ou deux versions). p_lib le détecte et le signale dans la console, aux superadmins et dans `p_lib status`.
:::

::: tip Pour essayer
[p_lib Lab](https://steamcommunity.com/sharedfiles/filedetails/?id=3851393586) montre chaque composant et lance tous les tests en jeu. [p_chat](https://steamcommunity.com/sharedfiles/filedetails/?id=3851692689), une chatbox complète, est le premier addon construit sur p_lib.
:::

## Commandes utiles

| Commande | Ce qu'elle fait |
|---|---|
| `p_lib status` | addons, versions, état du chargement, pilote de stockage |
| `p_lib menu` ou `!plib` dans le chat | menu de réglages : vos préférences, et les réglages serveur de chaque addon que vous pouvez modifier |
| `p_lib palette` | palette de commandes (liez-la à une touche, ou réglez `p_lib_palette_key`) |
| `p_lib config <clé> <JSON>` | changer un réglage depuis la console |
| `p_lib config_export <addon>` / `config_import <addon>` | sauvegarder ou restaurer les réglages d'un addon dans `data/p_lib/exports/` |
| `p_lib integrations` | gamemodes et addons détectés (DarkRP, ULX, véhicules...) |
| `p_lib report` | résumé à copier pour demander de l'aide, aussi enregistré dans `data/p_lib/report.txt` |
| `p_lib boot` | temps de chargement par phase et fichiers les plus lents |

La liste complète est dans la [référence des commandes](/fr/reference/commands).

## Permissions

Quand un mod admin compatible CAMI est installé (ULX, SAM, sAdmin, xAdmin, FAdmin de DarkRP), p_lib y déclare ses privilèges : accordez-les comme les autres. Sans CAMI, p_lib utilise les groupes (`user`, `admin`, `superadmin`) et le réglage `p_lib.permissionOverrides`.

Chaque addon reçoit un privilège `<addon>.config` (superadmin par défaut) pour modifier ses réglages serveur.

## Base de données

Par défaut, p_lib stocke ses données dans la base SQLite du serveur. Pour utiliser MySQL (module MySQLOO requis), créez `garrysmod/data/p_lib/database.json` :

```json
{ "driver": "mysql", "host": "127.0.0.1", "port": 3306, "user": "gmod", "password": "...", "database": "gmod" }
```

Les tables sont créées et les nouvelles colonnes ajoutées automatiquement. Installez la version de MySQLOO qui correspond au serveur : GMod tourne en 64 bits par défaut, c'est donc en général `gmsv_mysqloo_win64.dll` ou `gmsv_mysqloo_linux64.dll`. `p_lib status` affiche la plateforme, et la console nomme le fichier manquant.

## Le monde extérieur

Tout ce qui sort du jeu est **désactivé par défaut** :

- les requêtes HTTP sortantes (`p_lib.httpEnabled`, hôtes autorisés dans `p_lib.httpHosts`) ;
- le téléchargement d'images par les joueurs (`p_lib.imageHosts`) ;
- les flux audio (`p_lib.audioDomains`).
