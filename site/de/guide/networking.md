---
description: "Sicheres Netzwerk in Garry's Mod mit p_lib: typisierte und begrenzte Net-Nachrichten, Ratenlimits, Berechtigungen, Client-Anfragen mit Promises, große komprimierte Streams."
---

# Netzwerk

Der gesamte Netzwerkverkehr läuft über deklarierte Nachrichten. Eine Nachricht hat eine Richtung, eine feste Liste typisierter Felder mit Grenzen, ein optionales Ratenlimit und eine optionale Berechtigung. Alles, was nicht passt, wird **vor** Ihrem Handler verworfen und dem Absender angerechnet.

## Nachrichten

```lua
-- gemeinsame Datei
A.Net.Register("buy", {
    dir = "toServer",
    privilege = "use",
    rate = { 3, 1 },                                   -- 3 auf einmal, dann 1 pro Sekunde
    fields = {
        { "item", "str", 32 },                         -- String, höchstens 32 Zeichen
        { "qty", "u8", { min = 1, max = 10 } },
    },
})

A.Net.Register("receipt", {
    dir = "toClient",
    fields = { { "total", "u32" }, { "items", "list", { of = "u16", max = 32 } } },
})
```

```lua
-- Server
A.Net.Receive("buy", function(ply, data)
    -- data.item und data.qty sind schon geprüft
    A.Net.Send("receipt", { total = 120, items = { 1, 4 } }, ply)
end)

-- Client
A.Net.Receive("receipt", function(data) ... end)
A.Net.SendToServer("buy", { item = "apple", qty = 2 })
```

### Codecs {#codecs}

| Codec | Wert | Optionen |
|---|---|---|
| `u8 u16 u32` | vorzeichenlose Ganzzahl | `min`, `max` |
| `i8 i16 i32` | vorzeichenbehaftete Ganzzahl | `min`, `max` |
| `bool` | Boolean | |
| `float`, `double` | Zahl | |
| `vec`, `ang` | Vector, Angle | |
| `ent` | Entity | |
| `player` | Spieler, als Entity-Index mit so wenigen Bits wie für die Slotzahl nötig gesendet ; alles andere wird abgelehnt | `optional` (akzeptiert niemanden: `NULL`) |
| `color` | Color | |
| `str` | UTF-8-String, bereinigt | maximale Länge (Pflicht), `pattern`, `raw` |
| `steamid` | SteamID64 | |
| `data` | Binärstring | maximale Bytes |
| `list` | Liste | `of` (Codec), `max` (Pflicht) |
| `json` | beliebige Tabelle | **nur vom Server zum Client** |

Clients können nie `json` senden: Alles, was sie senden, hat eine feste Form und Größe. `net.ReadTable` und `net.ReadType` werden nie verwendet.

## Anfragen

Ein Client fragt, der Server antwortet, der Client bekommt einen Callback oder ein Promise.

```lua
A.Net.RegisterRequest("balance", { privilege = "use", rate = { 5, 2 }, reply = { { "money", "i32" } } })

-- Server
A.Net.Answer("balance", function(ply, data)
    if not ready(ply) then return false, "my_addon.errors.not_ready" end    -- Ablehnung mit einem Textschlüssel
    return true, { money = getMoney(ply) }
end)

-- Client
A.Net.RequestAsync("balance"):Then(function(reply) print(reply.money) end, function(err) print(A.L(err)) end)
A.Net.Request("balance", {}, function(ok, result) end, 5)                   -- Callback-Form, 5 s Zeitlimit
```

Ein Spieler ohne die Berechtigung bekommt sofort den Fehler `denied`, ein Spieler, der zu oft fragt, bekommt `rate`; `timeout` heißt, dass der Server nicht rechtzeitig geantwortet hat.

## Streams

Daten, die größer als eine Net-Nachricht (64 KB) sind, werden geteilt, komprimiert und wieder zusammengesetzt, mit einem Kontingent pro Spieler.

```lua
A.Net.RegisterStream("logs", { dir = "toClient", maxBytes = 1024 * 1024 })
A.Net.Stream("logs", util.TableToJSON(rows), ply, function() print("sent") end)
A.Net.ReceiveStream("logs", function(payload) ... end)

A.Net.RegisterStream("upload", { dir = "toServer", maxBytes = 256 * 1024, privilege = "use", json = true })
```

## Den Verkehr beobachten

`p_lib netstats` listet gesendete, empfangene und abgelehnte Nachrichten; `PLib.Net.AbuseCount(ply)` gibt die Zahl der abgelehnten Nachrichten eines Spielers, und mit dem Hook `PLib.Net.OnRejected` können Sie reagieren.
