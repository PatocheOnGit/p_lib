---
description: "Objets et inventaires pour les addons Garry's Mod : piles, poids, données par objet, inventaires sauvegardés et synchronisés avec leur seul propriétaire, actions validées par le serveur."
---

# Objets et inventaires

Ajoutez `"items"` à `uses`.

## Enregistrer des objets

Enregistrez les objets dans un fichier **partagé** pour que les clients connaissent leurs noms et icônes.

```lua
A.Items.Register("apple", {
    name = "my_addon.items.apple",       -- clé de phrase, peut être une table de pluriels
    icon = "heart",
    model = "models/props_junk/watermelon01.mdl",
    stack = 10,                          -- maximum par emplacement
    weight = 0.5,
    Use = function(ply, stack, inv, slot) -- s'exécute sur le serveur ; renvoyer false pour garder l'objet
        if ply:Health() >= ply:GetMaxHealth() then return false end
        ply:SetHealth(math.min(ply:GetMaxHealth(), ply:Health() + 10))
    end,
})

A.Items.Register("gem", {
    name = "my_addon.items.gem",
    icon = "star",
    stack = 5,
    data = { type = "struct", fields = { quality = { type = "int", min = 1, max = 5 } } },   -- données par pile
})

A.Items.Register("key", { name = "my_addon.items.key", icon = "lock", noDestroy = true })
```

Les ids d'objets sont préfixés : `A.Items.Id("apple")` vaut `my_addon.apple`.

## Inventaires

La logique d'inventaire est pure et fonctionne des deux côtés :

```lua
local inv = PLib.Items.Inventory({ slots = 24, maxWeight = 50 })
inv:Add(A.Items.Id("apple"), 12)                    -- remplit les piles existantes, puis les emplacements vides ; renvoie added, "full"
inv:Add(A.Items.Id("gem"), 1, { quality = 4 })      -- ne s'empile qu'avec les mêmes données
inv:Room(A.Items.Id("apple"))                       -- combien peuvent encore entrer (emplacements et poids)
inv:Remove(A.Items.Id("apple"), 2)
inv:Move(1, 5, 3)                                   -- déplacer, fusionner, séparer ou échanger
inv:Count(id), inv:Weight(), inv:FreeSlots(), inv:List()
```

## Inventaires des joueurs (serveur)

```lua
PLib.Items.EnablePlayerInventories()        -- chargement à la connexion, sauvegarde, synchronisation avec le propriétaire

local inv = PLib.Items.Of(ply)              -- inventaire chargé, ou nil pendant le chargement
PLib.Items.ForPlayer(ply):Then(function(inv) inv:Add(A.Items.Id("apple"), 3) end)

A.Items.Open("chest_12"):Then(function(chest) end)   -- tout autre inventaire, sauvegardé sous my_addon:chest_12
```

Les changements sont sauvegardés deux secondes après le dernier changement et à l'arrêt du serveur ; les inventaires sont stockés dans `p_lib_inventories`. Hooks : `PLib.Items.Changed(inv)`, `PLib.Items.CanUse(ply, inv, slot, stack)` et `PLib.Items.CanDestroy(...)` (renvoyer `false` pour bloquer).

## Client

```lua
local inv = PLib.Items.Mine()               -- votre inventaire, tenu à jour
local rows = PLib.Items.Describe(inv)       -- emplacement, id, quantité, nom traduit, icône, utilisable...
PLib.Items.Action("use", slot)              -- "use", "destroy", "move" (slot, to, count) ; renvoie une promesse
hook.Add("PLib.Items.Synced", "my_addon", function(inv) refreshMyUI() end)
```

Un joueur ne peut agir que sur son propre inventaire ; le serveur vérifie les emplacements, la définition de l'objet et les hooks. Les piles sauvegardées qui ne correspondent plus à leur définition (objet inconnu, trop nombreux, mauvaises données) sont écartées au chargement et journalisées.
