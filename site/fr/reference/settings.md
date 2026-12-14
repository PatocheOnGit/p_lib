---
description: "Tous les réglages serveur et préférences joueur de p_lib pour Garry's Mod, avec type, valeur par défaut, plage et réplication."
---

# Réglages

Réglages serveur de p_lib, modifiables dans le menu (`p_lib menu`), avec `p_lib config <clé> <JSON>`, ou exportables avec `p_lib config_export p_lib`. Il faut le privilège `p_lib.config`. Les réglages **répliqués** sont envoyés aux joueurs ; les autres ne quittent jamais le serveur.

Les réglages d'un module ou d'un pack n'existent que si un addon le charge.

## Général

| Clé | Type | Défaut | Plage | Répliqué | Signification |
|---|---|---|---|---|---|
| `p_lib.language` | enum | `"en"` | en, fr | oui | Langue du serveur |
| `p_lib.useGameLanguage` | bool | `false` |  | oui | Utiliser la langue du jeu de chaque joueur |
| `p_lib.chatCommands` | bool | `true` |  |  | Commandes de chat |
| `p_lib.chatPrefixes` | list | `["!","/"]` |  |  | Préfixes des commandes de chat |

## Contenu

| Clé | Type | Défaut | Plage | Répliqué | Signification |
|---|---|---|---|---|---|
| `p_lib.contentDelivery` | enum | `"workshop"` | workshop, none |  | Envoi du contenu |
| `p_lib.workshopId` | string | `""` |  |  | Item Workshop de p_lib |

## Sécurité

| Clé | Type | Défaut | Plage | Répliqué | Signification |
|---|---|---|---|---|---|
| `p_lib.permissionOverrides` | map | `{}` |  |  | Privilèges redéfinis (sans mod admin) |
| `p_lib.clientDiagnostics` | bool | `false` |  | oui | Signaler les erreurs des clients dans la console du serveur |

## Réseau

| Clé | Type | Défaut | Plage | Répliqué | Signification |
|---|---|---|---|---|---|
| `p_lib.streamChunksPerSecond` | int | `8` | 1 à 64 |  | Vitesse des gros transferts (morceaux par seconde) |

## Interface (ui)

| Clé | Type | Défaut | Plage | Répliqué | Signification |
|---|---|---|---|---|---|
| `p_lib.uiTheme` | string | `"dark"` |  | oui | Thème par défaut |
| `p_lib.uiThemeChoice` | bool | `true` |  | oui | Les joueurs peuvent choisir leur thème |
| `p_lib.uiAccent` | color | `Color(124, 158, 255)` |  | oui | Couleur d'accent |
| `p_lib.uiShaders` | bool | `true` |  | oui | Formes arrondies par shaders |
| `p_lib.toasts` | bool | `true` |  | oui | Notifications p_lib |
| `p_lib.toastPosition` | enum | `"right"` | right, left, top, bottom | oui | Position des notifications |
| `p_lib.toastSeconds` | int | `5` | 2 à 20 | oui | Durée des notifications (secondes) |
| `p_lib.restyleDerma` | bool | `false` |  | oui | Restyler les fenêtres popup de GMod |
| `p_lib.fontFallbackLanguages` | list | `["ru","uk","bg","el","ja","ko","zh"]` |  | oui | Langues qui utilisent la police de secours |

## Web (web)

| Clé | Type | Défaut | Plage | Répliqué | Signification |
|---|---|---|---|---|---|
| `p_lib.webEnabled` | bool | `true` |  | oui | Interfaces web (HTML) |
| `p_lib.webPool` | int | `1` | 0 à 4 | oui | Pages web préchargées (ouverture plus rapide, utilise de la mémoire) |
| `p_lib.webImageHosts` | list | `[]` |  | oui | Hôtes d'images distantes autorisés dans les interfaces web |

## Monde (world)

| Clé | Type | Défaut | Plage | Répliqué | Signification |
|---|---|---|---|---|---|
| `p_lib.zoneInterval` | number | `0.25` | 0,1 à 5 |  | Intervalle de vérification des zones (secondes) |
| `p_lib.afkSeconds` | int | `300` | 0 à 86400 | oui | AFK après (secondes, 0 = désactivé) |
| `p_lib.audioDomains` | list | `[]` |  | oui | Domaines autorisés pour les flux audio |

## Intégrations (pack)

| Clé | Type | Défaut | Plage | Répliqué | Signification |
|---|---|---|---|---|---|
| `p_lib.integrationsDisabled` | list | `[]` |  | oui | Intégrations désactivées (ids, voir p_lib integrations) |

## HTTP et images (pack)

| Clé | Type | Défaut | Plage | Répliqué | Signification |
|---|---|---|---|---|---|
| `p_lib.httpEnabled` | bool | `false` |  |  | Autoriser les requêtes HTTP sortantes du serveur |
| `p_lib.httpHosts` | list | `[]` |  |  | Hôtes que le serveur peut appeler (example.com ou *.example.com) |
| `p_lib.httpTimeout` | int | `10` | 1 à 60 |  | Délai HTTP (secondes) |
| `p_lib.httpMaxBytes` | int | `1048576` | 1024 à 8388608 |  | Plus grosse réponse HTTP acceptée (octets) |
| `p_lib.httpPerMinute` | int | `30` | 1 à 600 |  | Requêtes HTTP par minute et par addon |
| `p_lib.httpBackend` | enum | `"auto"` | auto, reqwest, chttp, gmod |  | Moteur HTTP (auto utilise gmsv_reqwest ou gmsv_chttp s'ils sont installés) |
| `p_lib.imageHosts` | list | `[]` |  | oui | Hôtes depuis lesquels les joueurs peuvent télécharger des images |
| `p_lib.imageMaxBytes` | int | `2097152` | 16384 à 8388608 | oui | Plus grosse image téléchargée (octets) |
| `p_lib.addonImageHosts` | bool | `true` |  | oui | Autoriser les hôtes d'images déclarés par les addons (voir p_lib hosts) |

## Objets (pack)

| Clé | Type | Défaut | Plage | Répliqué | Signification |
|---|---|---|---|---|---|
| `p_lib.itemsSlots` | int | `24` | 1 à 256 | oui | Emplacements d'un inventaire de joueur |
| `p_lib.itemsMaxWeight` | number | `50` | 0 à 100000 | oui | Poids maximum d'un inventaire de joueur (0 = sans limite) |

## Écrans (pack)

| Clé | Type | Défaut | Plage | Répliqué | Signification |
|---|---|---|---|---|---|
| `p_lib.screensDistance` | int | `700` | 64 à 4096 | oui | Distance à laquelle les écrans web sont dessinés |
| `p_lib.screensFps` | int | `30` | 1 à 60 | oui | Fréquence de rafraîchissement des écrans web (par seconde) |
| `p_lib.screensMax` | int | `6` | 1 à 32 | oui | Écrans web chargés en même temps dans le jeu d'un joueur |
| `p_lib.screensUnload` | int | `10` | 0 à 600 | oui | Secondes hors de portée avant qu'un écran web soit déchargé |

## Préférences joueur

Convars client, sauvegardées par le jeu, validées par leur schéma, listées dans le menu sous « Mes préférences ».

| Convar | Type | Défaut | Plage | Signification |
|---|---|---|---|---|
| `p_lib_language` | string | `""` |  | langue d'interface de ce joueur (vide = langue du serveur) |
| `p_lib_palette_key` | int | `0` | 0 à 512 | touche qui ouvre la palette de commandes (code de bouton, 0 = aucune ; ou liez une touche à p_lib palette) |
| `p_lib_screens_disable` | bool | `false` |  | masquer les écrans web sur les entités (meilleures performances) |
| `p_lib_ui_blur` | bool | `true` |  | flou derrière les fenêtres |
| `p_lib_ui_derma` | bool | `true` |  | restyler les fenêtres popup de GMod quand le serveur l'autorise |
| `p_lib_ui_motion` | bool | `true` |  | animations de l'interface |
| `p_lib_ui_scale` | number | `1` | 0,8 à 1,25 | échelle de l'interface (0,8 - 1,25) |
| `p_lib_ui_theme` | string | `""` |  | thème de l'interface (vide = défaut du serveur) |
| `p_lib_volume_effects` | number | `1` | 0 à 1 | volume des effets (0 - 1) |
| `p_lib_volume_music` | number | `1` | 0 à 1 | volume de la musique (0 - 1) |
| `p_lib_volume_ui` | number | `1` | 0 à 1 | volume de l'interface (0 - 1) |
| `p_lib_web_dev` | string | `""` |  | URL du serveur de dev des applications web (demande developer 1, localhost uniquement) |
| `p_lib_web_disable` | bool | `false` |  | ne jamais utiliser les interfaces web (repli natif) |

Les touches d'addons liées avec `PLib.Input.Action` sont aussi des préférences (`<prefix>_key_<action>`), lues par le serveur via userinfo.

Journaux de débogage : `p_lib_debug 1` (serveur) et `p_lib_debug_cl 1` (client).
