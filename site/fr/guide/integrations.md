---
description: "Une seule API pour DarkRP, Helix, NutScript, TTT, CPPI, simfphys, LVS, ULX et SAM : économie, métiers, police, véhicules et propriétaires sous forme de capacités dans p_lib."
---

# Intégrations

Ajoutez `"integrations"` à `uses`. Au lieu d'écrire `if DarkRP then ... elseif ix then ...`, demandez une **capacité** :

```lua
local economy = PLib.Capability("economy", ply, "Add")
if economy and economy.Get(ply) >= 100 then
    economy.Add(ply, -100)
    A.Notify(ply, "shop.paid", { price = economy.Format(100) })
end
```

`PLib.Capability(name, subject, method)` renvoie le premier fournisseur présent qui accepte ce sujet (un joueur, une entité) et possède la méthode.

## Capacités et adaptateurs {#capabilities-and-adapters}

| Capacité | Méthodes | Adaptateurs |
|---|---|---|
| `economy` | `Get(ply) Format(amount) CanAfford(ply, n) Add(ply, n)` | DarkRP, Helix, NutScript |
| `job` | `Name(ply) IsPolice(ply) IsMedic(ply) Set(ply, team)` | DarkRP |
| `police` | `IsArrested IsWanted WantedReason Arrest UnArrest Wanted UnWanted` | DarkRP |
| `owner` | `Get(ent)` | portes DarkRP, CPPI (protections de props) |
| `vehicle` | `Name Health Fuel SetFuel Repair Passengers` | simfphys, LVS, SVMod, VCMod |
| `admin` | `Name()` | ULX, SAM, sAdmin, xAdmin, FAdmin |
| `spectate` | `Start(target)` (client) | ULX, FAdmin |
| `gamemode` | `Name() IsRoleplay()` | DarkRP, Helix, NutScript, TTT, tout autre gamemode |

`p_lib integrations` liste ce qui a été détecté. Les propriétaires de serveur peuvent couper un adaptateur avec `p_lib.integrationsDisabled`.

## Votre propre fournisseur

```lua
PLib.Capabilities.Provide("economy", "my_addon.bank", {
    priority = 50,                                    -- la plus haute gagne
    detect = function() return MyBank ~= nil end,
    Handles = function(ply) return ply == nil or MyBank.HasAccount(ply) end,
    Get = function(ply) return MyBank.Balance(ply) end,
    Format = function(n) return MyBank.Format(n) end,
    Add = function(ply, n) return MyBank.Change(ply, n) end,
})
```

Ou un adaptateur complet avec plusieurs capacités : `PLib.Integrations.Add(id, { priority, detect, provides = { economy = {...}, job = {...} } })`. `PLib.Format.Money(n)` formate via l'économie active.
