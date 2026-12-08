---
description: "Réseau sécurisé pour Garry's Mod avec p_lib : messages net typés et bornés, limites de fréquence, privilèges, requêtes client avec promesses, gros flux compressés."
---

# Réseau

Tout le trafic réseau passe par des messages déclarés. Un message a une direction, une liste fixe de champs typés et bornés, une limite de fréquence optionnelle et un privilège optionnel. Tout ce qui ne correspond pas est rejeté **avant** votre code et compté contre l'expéditeur.

## Messages

```lua
-- fichier partagé
A.Net.Register("buy", {
    dir = "toServer",
    privilege = "use",
    rate = { 3, 1 },                                   -- 3 d'un coup, puis 1 par seconde
    fields = {
        { "item", "str", 32 },                         -- chaîne, 32 caractères maximum
        { "qty", "u8", { min = 1, max = 10 } },
    },
})

A.Net.Register("receipt", {
    dir = "toClient",
    fields = { { "total", "u32" }, { "items", "list", { of = "u16", max = 32 } } },
})
```

```lua
-- serveur
A.Net.Receive("buy", function(ply, data)
    -- data.item et data.qty sont déjà validés
    A.Net.Send("receipt", { total = 120, items = { 1, 4 } }, ply)
end)

-- client
A.Net.Receive("receipt", function(data) ... end)
A.Net.SendToServer("buy", { item = "apple", qty = 2 })
```

### Codecs {#codecs}

| Codec | Valeur | Options |
|---|---|---|
| `u8 u16 u32` | entier non signé | `min`, `max` |
| `i8 i16 i32` | entier signé | `min`, `max` |
| `bool` | booléen | |
| `float`, `double` | nombre | |
| `vec`, `ang` | Vector, Angle | |
| `ent` | entité | |
| `player` | joueur, envoyé comme son index d'entité sur juste assez de bits pour le nombre de places ; tout le reste est refusé | `optional` (accepte personne : `NULL`) |
| `color` | Color | |
| `str` | chaîne UTF-8, nettoyée | longueur maximale (obligatoire), `pattern`, `raw` |
| `steamid` | SteamID64 | |
| `data` | chaîne binaire | nombre d'octets maximum |
| `list` | liste | `of` (codec), `max` (obligatoire) |
| `json` | n'importe quelle table | **serveur vers client uniquement** |

Les clients ne peuvent jamais envoyer de `json` : tout ce qu'ils envoient a une forme et une taille fixes. `net.ReadTable` et `net.ReadType` ne sont jamais utilisés.

## Requêtes

Un client demande, le serveur répond, le client reçoit un callback ou une promesse.

```lua
A.Net.RegisterRequest("balance", { privilege = "use", rate = { 5, 2 }, reply = { { "money", "i32" } } })

-- serveur
A.Net.Answer("balance", function(ply, data)
    if not ready(ply) then return false, "my_addon.errors.not_ready" end    -- refus avec une clé de phrase
    return true, { money = getMoney(ply) }
end)

-- client
A.Net.RequestAsync("balance"):Then(function(reply) print(reply.money) end, function(err) print(A.L(err)) end)
A.Net.Request("balance", {}, function(ok, result) end, 5)                   -- forme callback, délai de 5 s
```

Un joueur sans le privilège reçoit tout de suite l'erreur `denied`, un joueur qui demande trop souvent reçoit `rate` ; `timeout` signifie que le serveur n'a pas répondu à temps.

## Flux

Les données plus grosses qu'un message net (64 Ko) sont découpées, compressées et réassemblées, avec un quota par joueur.

```lua
A.Net.RegisterStream("logs", { dir = "toClient", maxBytes = 1024 * 1024 })
A.Net.Stream("logs", util.TableToJSON(rows), ply, function() print("sent") end)
A.Net.ReceiveStream("logs", function(payload) ... end)

A.Net.RegisterStream("upload", { dir = "toServer", maxBytes = 256 * 1024, privilege = "use", json = true })
```

## Surveiller le trafic

`p_lib netstats` liste les messages envoyés, reçus et rejetés ; `PLib.Net.AbuseCount(ply)` donne le nombre de messages rejetés d'un joueur et le hook `PLib.Net.OnRejected` permet de réagir.
