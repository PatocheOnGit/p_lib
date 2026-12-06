---
description: "Exemple : votre propre monnaie Garry's Mod comme capacité economy de p_lib, utilisée par tous les addons et par le formatage de l'argent."
---

# Économie personnalisée

Votre propre monnaie, utilisée automatiquement par chaque addon p_lib qui demande la capacité `economy` (boutiques, `PLib.Format.Money`...), sauf si le gamemode en fournit une avec une priorité plus haute.

```lua
-- manifeste : uses = { "integrations", "data" }, files = { "sh_coins.lua" }
```

```lua
-- lua/coins/sh_coins.lua
local A = PLib.Get("coins")
local balances = setmetatable({}, { __mode = "k" })

PLib.Capabilities.Provide("economy", "coins.wallet", {
    priority = -100,                                 -- sous DarkRP, Helix, NutScript
    Format = function(n) return PLib.Format.Number(n, 0) .. " coins" end,
    Get = SERVER and function(ply) return balances[ply] or 0 end or nil,
    Add = SERVER and function(ply, n)
        local after = (balances[ply] or 0) + n
        if after < 0 then return false end
        balances[ply] = after
        A.Data.Player(ply).Set("balance", after)
        return true
    end or nil,
})

if SERVER then
    A.OnPlayerReady(function(ply)
        A.Data.Player(ply).Get("balance", 100):Then(function(n) balances[ply] = n end)
    end)
end
```

N'importe quel addon peut maintenant faire :

```lua
local economy = PLib.Capability("economy", ply, "Add")
economy.Add(ply, 25)
print(PLib.Format.Money(25))   -- "25 coins"
```
