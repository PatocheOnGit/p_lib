---
url: https://patocheongit.github.io/p_lib/examples/discord.md
description: >-
  Example: send Garry's Mod server kills to a Discord webhook with p_lib HTTP,
  an allowlist and batched messages.
---

# Discord logs

Send kills to a Discord channel, grouped every few seconds.

```lua
-- manifest: uses = { "http" }, files = { "sv_logs.lua" }
```

Server owner setup:

```
p_lib config p_lib.httpEnabled true
p_lib config p_lib.httpHosts ["discord.com"]
p_lib config discordlogs.webhook "https://discord.com/api/webhooks/123/abc"
```

```lua
-- lua/discordlogs/sv_logs.lua
local A = PLib.Get("discordlogs")

A.Config.Define("webhook", { category = "discord", type = "string", maxLength = 200, default = "" })   -- not replicated: stays on the server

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

* The webhook is a server-only setting; `Http.Discord` refuses anything that is not a Discord webhook URL.
* `A.Http` counts requests per addon (`p_lib.httpPerMinute`); batching keeps you far below it.
* `Http.Discord` disables mentions and cuts the message to 2000 characters, so a player named `@everyone` pings nobody.
