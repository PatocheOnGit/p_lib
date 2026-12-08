---
description: "Rede segura no Garry's Mod com o p_lib: mensagens net tipadas e limitadas, limites de taxa, privilégios, requisições do cliente com promises, streams grandes comprimidos."
---

# Rede

Todo o tráfego de rede passa por mensagens declaradas. Uma mensagem tem uma direção, uma lista fixa de campos tipados com limites, um limite de taxa opcional e um privilégio opcional. Tudo o que não bate é descartado **antes** do seu handler e contado contra quem enviou.

## Mensagens

```lua
-- arquivo compartilhado
A.Net.Register("buy", {
    dir = "toServer",
    privilege = "use",
    rate = { 3, 1 },                                   -- 3 de uma vez, depois 1 por segundo
    fields = {
        { "item", "str", 32 },                         -- string, no máximo 32 caracteres
        { "qty", "u8", { min = 1, max = 10 } },
    },
})

A.Net.Register("receipt", {
    dir = "toClient",
    fields = { { "total", "u32" }, { "items", "list", { of = "u16", max = 32 } } },
})
```

```lua
-- servidor
A.Net.Receive("buy", function(ply, data)
    -- data.item e data.qty já estão validados
    A.Net.Send("receipt", { total = 120, items = { 1, 4 } }, ply)
end)

-- cliente
A.Net.Receive("receipt", function(data) ... end)
A.Net.SendToServer("buy", { item = "apple", qty = 2 })
```

### Codecs {#codecs}

| Codec | Valor | Opções |
|---|---|---|
| `u8 u16 u32` | inteiro sem sinal | `min`, `max` |
| `i8 i16 i32` | inteiro com sinal | `min`, `max` |
| `bool` | booleano | |
| `float`, `double` | número | |
| `vec`, `ang` | Vector, Angle | |
| `ent` | entidade | |
| `player` | jogador, enviado como índice de entidade com o mínimo de bits para o número de slots ; qualquer outra coisa é recusada | `optional` (aceita ninguém: `NULL`) |
| `color` | Color | |
| `str` | string UTF-8, limpa | tamanho máximo (obrigatório), `pattern`, `raw` |
| `steamid` | SteamID64 | |
| `data` | string binária | máximo de bytes |
| `list` | lista | `of` (codec), `max` (obrigatório) |
| `json` | qualquer tabela | **só do servidor para o cliente** |

Os clientes nunca podem enviar `json`: tudo o que enviam tem forma e tamanho fixos. `net.ReadTable` e `net.ReadType` nunca são usados.

## Requisições

O cliente pergunta, o servidor responde, o cliente recebe um callback ou uma promise.

```lua
A.Net.RegisterRequest("balance", { privilege = "use", rate = { 5, 2 }, reply = { { "money", "i32" } } })

-- servidor
A.Net.Answer("balance", function(ply, data)
    if not ready(ply) then return false, "my_addon.errors.not_ready" end    -- recusa com uma chave de frase
    return true, { money = getMoney(ply) }
end)

-- cliente
A.Net.RequestAsync("balance"):Then(function(reply) print(reply.money) end, function(err) print(A.L(err)) end)
A.Net.Request("balance", {}, function(ok, result) end, 5)                   -- forma com callback, tempo limite de 5 s
```

Um jogador sem o privilégio recebe o erro `denied` na hora, um jogador que pede com frequência demais recebe `rate`; `timeout` significa que o servidor não respondeu a tempo.

## Streams

Dados maiores que uma mensagem net (64 KB) são divididos, comprimidos e remontados, com uma cota por jogador.

```lua
A.Net.RegisterStream("logs", { dir = "toClient", maxBytes = 1024 * 1024 })
A.Net.Stream("logs", util.TableToJSON(rows), ply, function() print("sent") end)
A.Net.ReceiveStream("logs", function(payload) ... end)

A.Net.RegisterStream("upload", { dir = "toServer", maxBytes = 256 * 1024, privilege = "use", json = true })
```

## Acompanhando o tráfego

`p_lib netstats` lista as mensagens enviadas, recebidas e recusadas; `PLib.Net.AbuseCount(ply)` dá o número de mensagens recusadas de um jogador e o hook `PLib.Net.OnRejected` permite reagir.
