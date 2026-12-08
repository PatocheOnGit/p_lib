---
description: "Tutoriel pas à pas : créer votre premier addon Garry's Mod avec p_lib, avec un manifeste, des traductions, un réglage, une commande console, une requête réseau et une fenêtre."
---

# Votre premier addon

On construit `greeter` : un réglage, un message traduit, une commande console, une requête réseau et une petite fenêtre. Environ 60 lignes.

## 1. Fichiers

```
greeter/
├─ addon.json
├─ lua/p_lib_addons/greeter.lua
└─ lua/greeter/
   ├─ lang/en.lua
   ├─ lang/fr.lua
   ├─ sh_greeter.lua
   ├─ sv_greeter.lua
   └─ cl_greeter.lua
```

Le préfixe d'un fichier décide où il s'exécute : `sv_` sur le serveur, `cl_` chez les joueurs (p_lib l'envoie), `sh_` des deux côtés. Les fichiers de langue sont chargés automatiquement.

## 2. Manifeste

```lua
-- lua/p_lib_addons/greeter.lua
return {
    id = "greeter",
    name = "Greeter",
    version = "1.0.0",
    prefix = "greet",                -- messages réseau greet.*, convars greet_*, tables greet_*
    requires = { p_lib = "^1.0" },
    uses = { "ui" },                 -- on veut le kit d'interface native
    root = "greeter/",
    files = { "sh_greeter.lua", "sv_greeter.lua", "cl_greeter.lua" },
}
```

## 3. Traductions

```lua
-- lua/greeter/lang/en.lua
return {
    welcome = "Welcome {name}, {n} players are online",
    stats = { one = "You have been greeted {n} time", other = "You have been greeted {n} times" },
    title = "Greeter",
    config = { message = "Show the welcome message" },
    commands = { stats = "Show how many times you were greeted" },
}
```

```lua
-- lua/greeter/lang/fr.lua
return {
    welcome = "Bienvenue {name}, {n} joueurs sont en ligne",
    stats = { one = "Tu as été accueilli {n} fois", other = "Tu as été accueilli {n} fois" },
    title = "Accueil",
    config = { message = "Afficher le message d'accueil" },
    commands = { stats = "Voir combien de fois tu as été accueilli" },
}
```

## 4. Code partagé

```lua
-- lua/greeter/sh_greeter.lua
local A = PLib.Get("greeter")

A.Config.Define("message", { category = "general", type = "bool", default = true, replicated = true })
A.Perm.Register("use", "user", "Use the greeter")

A.Net.RegisterRequest("stats", {
    privilege = "use",
    rate = { 3, 1 },
    reply = { { "count", "u16" } },
})
```

## 5. Serveur

```lua
-- lua/greeter/sv_greeter.lua
local A = PLib.Get("greeter")

A.Storage.Define("visits", {
    columns = { { "steamid", "text", primary = true, size = 20 }, { "count", "integer", default = 0 } },
})

local counts = {}

A.OnPlayerReady(function(ply)
    local sid = ply:SteamID64()
    A.Storage.First("visits", { steamid = sid }, function(row)
        counts[sid] = (row and row.count or 0) + 1
        A.Storage.Upsert("visits", { steamid = sid, count = counts[sid] }, { "steamid" })
        if A.Config.Get("message") then
            A.Notify(ply, "welcome", { name = ply:Nick(), n = player.GetCount() }, PLib.NOTIFY_SUCCESS)
        end
    end)
end)

A.Net.Answer("stats", function(ply)
    return true, { count = counts[ply:SteamID64()] or 0 }
end)
```

Le joueur ne reçoit qu'une clé et des arguments : le texte est traduit de son côté, dans sa langue.

## 6. Client

```lua
-- lua/greeter/cl_greeter.lua
local A = PLib.Get("greeter")
local UI = PLib.UI

local function open(count)
    local frame = UI.Frame(A.L("title"), { w = 0.25, h = 0.2, minW = 320, minH = 160 })
    UI.Label(frame:GetBody(), A.L("stats", { n = count }), "lg"):Dock(TOP)
    frame:Open()
end

A.Commands.Add("stats", {
    realm = "client",
    privilege = "use",
    help = "commands.stats",
    run = function()
        A.Net.RequestAsync("stats"):Then(function(reply) open(reply.count) end)
    end,
})
```

Tapez `greeter stats` dans la console. La requête est limitée en fréquence et le privilège `greeter.use` est vérifié avant d'arriver dans `Answer`.

## 7. Ce que vous avez gratuitement

- `greeter.message` apparaît dans le menu de réglages (`p_lib menu`) pour les superadmins, avec son libellé traduit.
- `greeter help` liste les commandes avec leur aide traduite.
- Un joueur qui inonde `greet.stats` est coupé et compté (`p_lib netstats`).
- Si p_lib manque ou est trop ancien, l'addon ne se charge pas et la raison est affichée.

## 8. Autocomplétion dans VS Code

Avec l'extension Lua Language Server (`sumneko.lua`), ajoutez les définitions de p_lib au `.luarc.json` de votre addon :

```json
{ "workspace.library": ["chemin/vers/p_lib/luals/library"] }
```

Le dossier `luals` est dans le [dépôt](https://github.com/PatocheOnGit/p_lib/tree/main/luals). Vous obtenez l'autocomplétion, la documentation et la vérification des types pour `PLib.*` et pour le contexte `A.*` : `A.Confg` ou `A.Config.Define(42, ...)` sont soulignés.

Continuez avec les [Concepts de base](./concepts), ou lisez le [Lab](https://github.com/PatocheOnGit/p_lib/tree/main/p_lib_lab) pour un addon complet.
