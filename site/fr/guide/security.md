---
description: "Règles de sécurité pour les addons Garry's Mod : autorité du serveur, validation des messages net, ni RunString ni ReadTable, données ciblées, SQL sûr, pages web strictes."
---

# Règles de sécurité

p_lib applique ces règles pour vous ; suivez-les aussi dans votre propre code.

1. **Le serveur décide.** Les joueurs envoient des intentions (acheter ceci, utiliser cela). Votre code revérifie les faits : argent, distance, délai, propriété.
2. **Chaque message client a un schéma.** Champs typés et bornés, limite de fréquence, privilège. Les messages invalides sont rejetés avant votre code et comptés. Les clients ne peuvent pas envoyer de `json`.
3. **Jamais** de `SendLua`, `BroadcastLua`, `RunString`/`CompileString` sur des données reçues, de `net.ReadTable`/`ReadType` côté serveur, de variables NW2, ni de `SetAllowLua(true)`.
4. **N'envoyez qu'aux joueurs qui en ont besoin.** L'état des joueurs a des règles de visibilité ; les réglages non répliqués ne quittent jamais le serveur ; les inventaires ne vont qu'à leur propriétaire.
5. **Tout est borné.** Les chaînes ont une longueur maximale, les listes une taille maximale, les flux un quota par joueur, les requêtes une limite.
6. **Les permissions échouent fermées.** Une réponse inconnue ou en attente vaut un refus.
7. **SQL uniquement via l'API déclarative** : des paramètres partout, jamais de chaînes construites à la main.
8. **Pages web** : CSP stricte, texte échappé, un seul point d'entrée, gestionnaires vérifiés par schéma. La page n'est pas de confiance.
9. **Aucun appel sortant par défaut.** HTTP, téléchargement d'images et flux audio sont coupés tant que le propriétaire n'autorise pas des hôtes ; un joueur ne choisit jamais une URL. Les addons peuvent déclarer leurs propres hôtes d'images : `p_lib hosts` les liste et `p_lib.addonImageHosts` les coupe.
10. **Le contenu téléchargé est vérifié** : hôte autorisé, taille plafonnée, vrai PNG ou JPEG.

Le texte reçu des joueurs est nettoyé (`PLib.Util.Sanitize`) : caractères de contrôle, inversions bidirectionnelles et caractères de largeur nulle sont retirés, l'UTF-8 invalide est refusé.
