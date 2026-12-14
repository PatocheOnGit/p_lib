---
url: https://patocheongit.github.io/p_lib/examples/economy.md
description: >-
  Example: your own Garry's Mod currency as a p_lib economy capability, used by
  every addon and by money formatting.
---

# Custom economy

Your own currency, used automatically by every p_lib addon that asks for the `economy` capability (shops, `PLib.Format.Money`...), unless the gamemode provides one with a higher priority.

```lua
-- manifest: uses = { "integrations", "data" }, files = { "sh_coins.lua" }
```

```lua
-- lua/coins/sh_coins.lua
local A = PLib.Get("coins")
local balances = setmetatable({}, { __mode = "k" })

PLib.Capabilities.Provide("economy", "coins.wallet", {
    priority = -100,                                 -- below DarkRP, Helix, NutScript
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

Any addon can now do:

```lua
local economy = PLib.Capability("economy", ply, "Add")
economy.Add(ply, 25)
print(PLib.Format.Money(25))   -- "25 coins"
```
