---
url: https://patocheongit.github.io/p_lib/guide/networking.md
description: >-
  Secure Garry's Mod networking with p_lib: typed and bounded net messages, rate
  limits, privileges, client requests with promises, large compressed streams.
---

# Networking

All network traffic goes through declared messages. A message has a direction, a fixed list of typed fields with limits, an optional rate limit and an optional privilege. Anything that does not match is dropped **before** your handler and counted against the sender.

## Messages

```lua
-- shared file
A.Net.Register("buy", {
    dir = "toServer",
    privilege = "use",
    rate = { 3, 1 },                                   -- 3 at once, then 1 per second
    fields = {
        { "item", "str", 32 },                         -- string, 32 characters max
        { "qty", "u8", { min = 1, max = 10 } },
    },
})

A.Net.Register("receipt", {
    dir = "toClient",
    fields = { { "total", "u32" }, { "items", "list", { of = "u16", max = 32 } } },
})
```

```lua
-- server
A.Net.Receive("buy", function(ply, data)
    -- data.item and data.qty are already validated
    A.Net.Send("receipt", { total = 120, items = { 1, 4 } }, ply)
end)

-- client
A.Net.Receive("receipt", function(data) ... end)
A.Net.SendToServer("buy", { item = "apple", qty = 2 })
```

### Codecs

| Codec | Value | Options |
|---|---|---|
| `u8 u16 u32` | unsigned integer | `min`, `max` |
| `i8 i16 i32` | signed integer | `min`, `max` |
| `bool` | boolean | |
| `float`, `double` | number | |
| `vec`, `ang` | Vector, Angle | |
| `ent` | entity | |
| `player` | player, sent as its entity index on as few bits as the slot count needs ; anything else is refused | `optional` (accepts nobody: `NULL`) |
| `color` | Color | |
| `str` | UTF-8 string, cleaned | max length (required), `pattern`, `raw` |
| `steamid` | SteamID64 | |
| `data` | binary string | max bytes |
| `list` | list | `of` (codec), `max` (required) |
| `json` | any table | **server to client only** |

Clients can never send `json`: everything they send has a fixed shape and size. `net.ReadTable` and `net.ReadType` are never used.

## Requests

A client asks, the server answers, the client gets a callback or a promise.

```lua
A.Net.RegisterRequest("balance", { privilege = "use", rate = { 5, 2 }, reply = { { "money", "i32" } } })

-- server
A.Net.Answer("balance", function(ply, data)
    if not ready(ply) then return false, "my_addon.errors.not_ready" end    -- refusal with a phrase key
    return true, { money = getMoney(ply) }
end)

-- client
A.Net.RequestAsync("balance"):Then(function(reply) print(reply.money) end, function(err) print(A.L(err)) end)
A.Net.Request("balance", {}, function(ok, result) end, 5)                   -- callback form, 5 s timeout
```

A player without the privilege gets the error `denied` right away, a player asking too often gets `rate`; `timeout` means the server did not answer in time.

## Streams

Payloads bigger than a net message (64 KB) are split, compressed and reassembled, with a per-player quota.

```lua
A.Net.RegisterStream("logs", { dir = "toClient", maxBytes = 1024 * 1024 })
A.Net.Stream("logs", util.TableToJSON(rows), ply, function() print("sent") end)
A.Net.ReceiveStream("logs", function(payload) ... end)

A.Net.RegisterStream("upload", { dir = "toServer", maxBytes = 256 * 1024, privilege = "use", json = true })
```

## Watching the traffic

`p_lib netstats` lists messages sent, received and rejected; `PLib.Net.AbuseCount(ply)` gives the number of rejected messages of a player and the hook `PLib.Net.OnRejected` lets you react.
