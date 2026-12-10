---
url: https://patocheongit.github.io/p_lib/guide/items.md
description: >-
  Items and inventories for Garry's Mod addons: stacks, weight, per-item data,
  saved inventories synced to their owner only, server-validated actions.
---

# Items and inventories

Add `"items"` to `uses`.

## Registering items

Register items in a **shared** file so clients know their names and icons.

```lua
A.Items.Register("apple", {
    name = "my_addon.items.apple",       -- phrase key, may be a plural table
    icon = "heart",
    model = "models/props_junk/watermelon01.mdl",
    stack = 10,                          -- max per slot
    weight = 0.5,
    Use = function(ply, stack, inv, slot) -- runs on the server ; return false to keep the item
        if ply:Health() >= ply:GetMaxHealth() then return false end
        ply:SetHealth(math.min(ply:GetMaxHealth(), ply:Health() + 10))
    end,
})

A.Items.Register("gem", {
    name = "my_addon.items.gem",
    icon = "star",
    stack = 5,
    data = { type = "struct", fields = { quality = { type = "int", min = 1, max = 5 } } },   -- per-stack data
})

A.Items.Register("key", { name = "my_addon.items.key", icon = "lock", noDestroy = true })
```

Item ids are prefixed: `A.Items.Id("apple")` is `my_addon.apple`.

## Inventories

The inventory logic is pure and works on both realms:

```lua
local inv = PLib.Items.Inventory({ slots = 24, maxWeight = 50 })
inv:Add(A.Items.Id("apple"), 12)                    -- fills existing stacks, then empty slots ; returns added, "full"
inv:Add(A.Items.Id("gem"), 1, { quality = 4 })      -- stacks only with the same data
inv:Room(A.Items.Id("apple"))                       -- how many more fit (slots and weight)
inv:Remove(A.Items.Id("apple"), 2)
inv:Move(1, 5, 3)                                   -- move, merge, split or swap
inv:Count(id), inv:Weight(), inv:FreeSlots(), inv:List()
```

## Player inventories (server)

```lua
PLib.Items.EnablePlayerInventories()        -- load on join, save, sync to the owner

local inv = PLib.Items.Of(ply)              -- loaded inventory, or nil while loading
PLib.Items.ForPlayer(ply):Then(function(inv) inv:Add(A.Items.Id("apple"), 3) end)

A.Items.Open("chest_12"):Then(function(chest) end)   -- any other inventory, saved under my_addon:chest_12
```

Changes are saved two seconds after the last change and when the server shuts down; inventories are stored in `p_lib_inventories`. Hooks: `PLib.Items.Changed(inv)`, `PLib.Items.CanUse(ply, inv, slot, stack)` and `PLib.Items.CanDestroy(...)` (return `false` to block).

## Client

```lua
local inv = PLib.Items.Mine()               -- your inventory, kept in sync
local rows = PLib.Items.Describe(inv)       -- slot, id, count, translated name, icon, usable...
PLib.Items.Action("use", slot)              -- "use", "destroy", "move" (slot, to, count) ; returns a promise
hook.Add("PLib.Items.Synced", "my_addon", function(inv) refreshMyUI() end)
```

A player can only act on their own inventory; the server checks the slots, the item definition and the hooks. Saved stacks that no longer match their definition (unknown item, too many, bad data) are dropped on load and logged.
