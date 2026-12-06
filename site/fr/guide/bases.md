---
description: "Bases SWEP et SENT pour Garry's Mod avec p_lib : variables réseau, délais prédits, traces compensées en lag, distance d'utilisation et noms traduits."
---

# Bases d'armes et d'entités

Ajoutez `"bases"` à `uses`, et enregistrez vos classes dans un fichier **partagé**.

## Arme

```lua
PLib.Bases.Weapon("my_scanner", {
    PLibName = "my_addon.weapons.scanner",      -- PrintName traduit, mis à jour au changement de langue
    Category = "My addon",
    Spawnable = true,
    PLibCooldown = 0.4,                         -- secondes entre deux actions primaire/secondaire
    PLibRange = 2048,
    PLibVars = { { "Int", "Mode" } },           -- NetworkVars : SetMode / GetMode
    PLibPrimary = function(self)
        local tr = self:PLibTrace()             -- compensée en lag côté serveur
        self:PLibFirstTime(function() self:EmitSound("buttons/blip1.wav") end)
        if SERVER and tr.Hit then self:PLibNotify("my_addon", "scan", { target = tostring(tr.Entity) }) end
    end,
    PLibSecondary = function(self) self:SetMode(1 - self:GetMode()) end,
})
```

`self:PLibAction(seconds)` est un délai réseau prédit : il renvoie `true` et arme le délai, ou `false` tant qu'il court.

## Entité

```lua
PLib.Bases.Entity("my_crate", {
    PLibName = "my_addon.entities.crate",
    Category = "My addon",
    Spawnable = true,
    PLibModel = "models/items/item_item_crate.mdl",
    PLibUseDistance = 120,                      -- utilisable seulement à cette distance
    PLibUseCooldown = 0.5,                      -- par joueur
    PLibVars = { { "Int", "Opened" } },
    PLibUse = function(self, ply)               -- serveur
        self:SetOpened(self:GetOpened() + 1)
    end,
    PLibDrawInfo = function(self) end,          -- client, après le dessin du modèle
})
```

- La base règle le modèle, la physique et `SIMPLE_USE` côté serveur.
- `self:PLibOwner()` utilise la capacité `owner` (portes DarkRP, CPPI), puis le propriétaire défini par `PLib.Entities.Spawn`.
- `PLibInit` et `PLibRemove` s'exécutent des deux côtés.
- `PLibScreen` attache une application web à l'entité ([Écrans](./screens)).
