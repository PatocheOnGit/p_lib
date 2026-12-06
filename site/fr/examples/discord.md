---
description: "Exemple : envoyer les kills d'un serveur Garry's Mod vers un webhook Discord avec le HTTP de p_lib, une liste d'hôtes autorisés et des messages groupés."
---

# Logs Discord

Envoyer les kills dans un salon Discord, groupés toutes les quelques secondes.

```lua
-- manifeste : uses = { "http" }, files = { "sv_logs.lua" }
```

Configuration par le propriétaire du serveur :

```
p_lib config p_lib.httpEnabled true
p_lib config p_lib.httpHosts ["discord.com"]
p_lib config discordlogs.webhook "https://discord.com/api/webhooks/123/abc"
```

```lua
-- lua/discordlogs/sv_logs.lua
local A = PLib.Get("discordlogs")

A.Config.Define("webhook", { category = "discord", type = "string", maxLength = 200, default = "" })   -- non répliqué : reste sur le serveur

local queue = PLib.Scheduler.Batch("discordlogs.kills", 5, function(lines)
    local webhook = A.Config.Get("webhook")
    if webhook == "" then return end
    A.Http.Discord(webhook, { content = table.concat(lines, "\n") }):Catch(function(err)
        A.Log.Warn("Discord message failed: %s", tostring(err))
    end)
end)

hook.Add("PlayerDeath", "discordlogs", function(victim, _, attacker)
    if not IsValid(attacker) or not attacker:IsPlayer() or attacker == victim then return end
    queue(string.format("%s killed %s", attacker:Nick(), victim:Nick()))
end)
```

- Le webhook est un réglage réservé au serveur ; `Http.Discord` refuse tout ce qui n'est pas une URL de webhook Discord.
- `A.Http` compte les requêtes par addon (`p_lib.httpPerMinute`) ; grouper les messages vous garde loin de la limite.
- `Http.Discord` désactive les mentions et coupe le message à 2000 caractères : un joueur nommé `@everyone` ne mentionne personne.
