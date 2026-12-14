---
url: https://patocheongit.github.io/p_lib/guide/bases.md
description: >-
  SWEP and SENT bases for Garry's Mod with p_lib: networked variables, predicted
  cooldowns, lag-compensated traces, use distance and translated names.
---

# Weapon and entity bases

Add `"bases"` to `uses`, and register your classes in a **shared** file.

## Weapon

```lua
PLib.Bases.Weapon("my_scanner", {
    PLibName = "my_addon.weapons.scanner",      -- translated PrintName, updated when the language changes
    Category = "My addon",
    Spawnable = true,
    PLibCooldown = 0.4,                         -- seconds between primary/secondary actions
    PLibRange = 2048,
    PLibVars = { { "Int", "Mode" } },           -- NetworkVars: SetMode / GetMode
    PLibPrimary = function(self)
        local tr = self:PLibTrace()             -- lag compensated on the server
        self:PLibFirstTime(function() self:EmitSound("buttons/blip1.wav") end)
        if SERVER and tr.Hit then self:PLibNotify("my_addon", "scan", { target = tostring(tr.Entity) }) end
    end,
    PLibSecondary = function(self) self:SetMode(1 - self:GetMode()) end,
})
```

`self:PLibAction(seconds)` is a networked, predicted cooldown: it returns `true` and arms the cooldown, or `false` while it runs.

## Entity

```lua
PLib.Bases.Entity("my_crate", {
    PLibName = "my_addon.entities.crate",
    Category = "My addon",
    Spawnable = true,
    PLibModel = "models/items/item_item_crate.mdl",
    PLibUseDistance = 120,                      -- Use only within this distance
    PLibUseCooldown = 0.5,                      -- per player
    PLibVars = { { "Int", "Opened" } },
    PLibUse = function(self, ply)               -- server
        self:SetOpened(self:GetOpened() + 1)
    end,
    PLibDrawInfo = function(self) end,          -- client, after the model is drawn
})
```

* The base sets the model, physics and `SIMPLE_USE` on the server.
* `self:PLibOwner()` uses the owner capability (DarkRP doors, CPPI), then the owner set by `PLib.Entities.Spawn`.
* `PLibInit` and `PLibRemove` run on both realms.
* `PLibScreen` attaches a web app to the entity ([Screens](./screens)).
