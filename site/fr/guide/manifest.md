---
description: "Référence du manifeste d'addon p_lib pour Garry's Mod : id, version, dépendances et plages semver, modules, contenu Workshop, fichiers et dossiers d'extension."
---

# Manifeste

Un fichier par addon, `lua/p_lib_addons/<id>.lua`, qui renvoie une table.

```lua
return {
    id = "my_addon",
    name = "My addon",
    version = "1.2.0",
    prefix = "mad",
    command = "my_addon",
    requires = { p_lib = "^1.0", other_addon = "^2.0" },
    after = { "vigil?" },
    uses = { "ui", "web", "items" },
    content = { "self" },
    root = "my_addon/",
    files = { "sh_settings.lua", "sv_logic.lua", "cl_ui.lua", "web/*", "tests/*" },
    dropins = { "my_addon_ext/" },
}
```

| Champ | Requis | Signification |
|---|---|---|
| `id` | oui | `[a-zA-Z][a-zA-Z0-9_]*`, 32 caractères maximum, unique ; `p_lib` est réservé |
| `version` | oui | `x.y.z` |
| `root` | oui | dossier sous `lua/`, terminé par `/` |
| `name` | | nom affiché (journaux, menu) ; l'id par défaut |
| `prefix` | | préfixe court des messages réseau, convars et tables ; l'id par défaut, 16 caractères maximum |
| `command` | | commande console de l'addon ; l'id par défaut |
| `requires` | | `{ p_lib = plage, autre_id = plage }` ; l'addon est ignoré si une dépendance manque, a échoué ou est trop ancienne |
| `after` | | ordre souple : charger après ces addons s'ils sont présents (`?` les marque optionnels) |
| `uses` | | modules et packs optionnels de p_lib (voir [Concepts de base](./concepts#modules-and-packs)) |
| `content` | | items Workshop à envoyer aux joueurs : des ids, ou `"self"` pour l'item de l'addon (trouvé automatiquement) |
| `files` | | fichiers à charger dans l'ordre, relatifs à `root` ; `dossier/*` charge un dossier par ordre alphabétique |
| `dropins` | | dossiers sous `lua/` que d'autres addons peuvent remplir, chargés après `files` |

## Plages de versions

| Plage | Accepte |
|---|---|
| `^1.2` | 1.2.0 et plus, sous 2.0.0 (en 0.x : même mineure) |
| `~1.2.0` | 1.2.x |
| `>=1.2` | 1.2.0 et plus |
| `1.2.3` | exactement 1.2.3 |
| `*` | tout |

## Fichiers de langue

Les fichiers `lua/<root>lang/<code>.lua` sont chargés avant `files` dans l'espace de noms de l'addon. Voir [Traductions](./i18n).

## Un message clair quand p_lib manque

Copiez l'autorun de 10 lignes du Lab dans `lua/autorun/<id>_check.lua` : il affiche un message (et prévient les superadmins) quand p_lib n'est pas installé ou a refusé de charger l'addon.

```lua
hook.Add("InitPostEntity", "my_addon.check", function()
    if PLib and PLib.Get and PLib.Get("my_addon") then return end
    local text = PLib and "My addon did not load: type p_lib status in the server console" or "My addon needs the p_lib addon"
    MsgC(Color(255, 90, 90), "[My addon] ", Color(255, 255, 255), text, "\n")
end)
```
