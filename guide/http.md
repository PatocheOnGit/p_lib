---
url: https://patocheongit.github.io/p_lib/guide/http.md
description: >-
  Outgoing HTTP from a Garry's Mod server with p_lib: host allowlist, rate
  limits, Discord webhooks, JSON helpers, and safe image downloads for players.
---

# HTTP and images

Add `"http"` to `uses`.

## Server requests

Off by default. The server owner turns them on and lists the allowed hosts:

```
p_lib config p_lib.httpEnabled true
p_lib config p_lib.httpHosts ["discord.com", "*.example.org"]
```

```lua
A.Http.Get("https://api.example.org/status"):Then(function(res)
    local data = A.Http.JSON(res)               -- bounded JSON decode
    print(res.code, res.ms, data and data.ok)
end, function(err) A.Log.Warn("status failed: %s", err) end)

A.Http.PostJSON("https://api.example.org/events", { kind = "round_end", winner = name })
A.Http.Discord(webhookUrl, { content = "Round over", embeds = { ... } })
```

Rules applied to every request:

* HTTPS only, host in `p_lib.httpHosts` (`*.example.org` matches subdomains only), no credentials in the URL;
* headers without line breaks, body up to 1 MB, response up to `p_lib.httpMaxBytes`, timeout `p_lib.httpTimeout`;
* `p_lib.httpPerMinute` requests per minute and per addon;
* never use a URL typed by a player.

`Http.Discord` checks the webhook URL, cuts the message to 2000 characters and disables mentions.

## Images for players (client)

```lua
PLib.Images.Get("https://cdn.example.org/banner.png"):Then(function(img)
    surface.SetMaterial(img.material)          -- native
    view:Set("banner", img.asset)               -- or in a web page (asset:// URL)
end)
```

Hosts must be in `p_lib.imageHosts` (empty by default). Only real PNG and JPEG files up to `p_lib.imageMaxBytes` are kept, cached in `data/p_lib/images/`.
