---
description: "Comandos de console e chat para addons de Garry's Mod com o p_lib: argumentos tipados, busca de jogador, durações, privilégios, ajuda traduzida."
---

# Comandos

Cada addon ganha um comando de console (o `command` do manifesto, por padrão o id) com subcomandos, argumentos tipados, privilégios e ajuda traduzida.

```lua
A.Commands.Add("give", {
    privilege = "admin",                  -- my_addon.admin
    help = "commands.give",               -- chave de frase do addon
    chat = { "give" },                    -- também !give / /give no chat
    args = {
        { "target", "player" },
        { "amount", "int", min = 1, max = 1000 },
        { "reason", "rest", max = 120, optional = true, default = "" },
    },
    run = function(ctx, args)
        giveMoney(args.target, args.amount)
        ctx:Reply("given", { name = args.target:Nick(), n = args.amount }, PLib.NOTIFY_SUCCESS)
    end,
})
```

```
my_addon give Bob 50 for the event
my_addon help
```

## Tipos de argumento

| Tipo | Aceita | Opções |
|---|---|---|
| `player` | parte do nome, SteamID, SteamID64, `#userid`, `^` ou `@me` (você mesmo) ; nomes ambíguos são recusados | |
| `steamid` | SteamID ou SteamID64 | |
| `int`, `number` | número | `min`, `max` |
| `string` | uma palavra (ou entre aspas), limpa | `max` |
| `rest` | o resto da linha | `max` |
| `duration` | `30m`, `2h`, `1d`, `1h30m`, `perm` | `unit` (unidade para um número sem sufixo) |
| `bool` | `on/off`, `true/false`, `1/0`, `yes/no`, `oui/non` | |
| `enum` | um dos `values` | `values` |

Qualquer argumento pode ser `optional = true` com um `default`.

## Contexto

`run(ctx, args)` recebe:

- `ctx.actor`: o jogador, ou `PLib.Console`;
- `ctx:Reply(key, args, kind)`: resposta traduzida (notificação para jogadores, linha de console para o servidor);
- `ctx:Print(text)`: linha de console crua para quem executou.

## Realms

Por padrão os comandos rodam no servidor: digitada num cliente, a linha é repassada e verificada lá. `realm = "client"` roda localmente no cliente (para abrir uma janela, por exemplo); `realm = "shared"` roda onde foi digitado.

## Chat

`chat = { "word" }` adiciona `!word` e `/word` (prefixos em `p_lib.chatPrefixes`). `A.Commands.ChatAlias("shop")` faz `!shop <sub> ...` rodar o comando do addon. Os comandos de chat podem ser desligados com `p_lib.chatCommands`.
