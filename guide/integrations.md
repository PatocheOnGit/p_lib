---
url: https://patocheongit.github.io/p_lib/guide/integrations.md
description: >-
  One API over DarkRP, Helix, NutScript, TTT, CPPI, simfphys, LVS, ULX and SAM:
  economy, jobs, police, vehicles and owners as capabilities in p_lib.
---

# Integrations

Add `"integrations"` to `uses`. Instead of writing `if DarkRP then ... elseif ix then ...`, ask for a **capability**:

```lua
local economy = PLib.Capability("economy", ply, "Add")
if economy and economy.Get(ply) >= 100 then
    economy.Add(ply, -100)
    A.Notify(ply, "shop.paid", { price = economy.Format(100) })
end
```

`PLib.Capability(name, subject, method)` returns the first provider that is present, accepts this subject (a player, an entity) and has the method.

## Capabilities and adapters

| Capability | Methods | Adapters |
|---|---|---|
| `economy` | `Get(ply) Format(amount) CanAfford(ply, n) Add(ply, n)` | DarkRP, Helix, NutScript |
| `job` | `Name(ply) IsPolice(ply) IsMedic(ply) Set(ply, team)` | DarkRP |
| `police` | `IsArrested IsWanted WantedReason Arrest UnArrest Wanted UnWanted` | DarkRP |
| `owner` | `Get(ent)` | DarkRP doors, CPPI (prop protections) |
| `vehicle` | `Name Health Fuel SetFuel Repair Passengers` | simfphys, LVS, SVMod, VCMod |
| `admin` | `Name()` | ULX, SAM, sAdmin, xAdmin, FAdmin |
| `spectate` | `Start(target)` (client) | ULX, FAdmin |
| `gamemode` | `Name() IsRoleplay()` | DarkRP, Helix, NutScript, TTT, any other gamemode |

`p_lib integrations` lists what was detected. Server owners can turn an adapter off with `p_lib.integrationsDisabled`.

## Your own provider

```lua
PLib.Capabilities.Provide("economy", "my_addon.bank", {
    priority = 50,                                    -- higher wins
    detect = function() return MyBank ~= nil end,
    Handles = function(ply) return ply == nil or MyBank.HasAccount(ply) end,
    Get = function(ply) return MyBank.Balance(ply) end,
    Format = function(n) return MyBank.Format(n) end,
    Add = function(ply, n) return MyBank.Change(ply, n) end,
})
```

Or a full adapter with several capabilities: `PLib.Integrations.Add(id, { priority, detect, provides = { economy = {...}, job = {...} } })`. `PLib.Format.Money(n)` formats through the active economy.
