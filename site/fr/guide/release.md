---
description: "Publier un addon Garry's Mod construit sur p_lib : vérifications, contenu Workshop, items requis, items non répertoriés, versions et builds de release."
---

# Publier un addon

## Avant de publier

1. `luajit ../p_lib/tools/check.lua --root lua` : vérification statique, puis `luajit ../p_lib/tests/run.lua --addon .` : tests hors jeu ([Tests](./testing)).
2. Vos suites passent en jeu : `p_lib test my_addon all`.
3. Les bundles web sont à jour : `node web/build.mjs --check` (ou reconstruisez-les).
4. Chaque fichier de langue a les mêmes clés que `en.lua`.

## Workshop

- Augmentez `version` dans le manifeste, gardez `requires = { p_lib = "^1.0" }`.
- Les ressources de l'addon (matériaux, polices, sons) vont dans son propre item ; `content = { "self" }` dans le manifeste fait que le serveur l'envoie aux joueurs.
- Les chemins des fichiers du Workshop doivent être en minuscules.
- Déclarez p_lib comme **item requis** de votre item Workshop.
- Publiez avec gmpublisher ou `gmad` + `gmpublish`. Les items destinés à un seul serveur peuvent rester **Non répertoriés** (pas Cachés : les joueurs ne pourraient pas télécharger le contenu).

## Builds de release

p_lib gère des releases groupées : chaque fichier d'origine devient une fonction enregistrée avec `PLib.Packed.Add(addon, build, path, fn)` dans quelques fichiers `lua/p_lib_packed/<addon>_sh_N.lua` / `_sv_N.lua` (les fichiers serveur ne vont jamais dans un bundle envoyé aux joueurs). Le chargeur exécute ces fonctions au lieu de compiler un fichier à la fois, ce qui divise le temps de chargement par 8 environ. Une copie de développement installée à côté d'une release est signalée.

## Versions

p_lib suit le versionnage sémantique : `^1.0` accepte toutes les versions 1.x. Les changements incompatibles n'arrivent qu'avec une nouvelle version majeure.
