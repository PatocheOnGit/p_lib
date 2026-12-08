---
description: "O contexto de addon do p_lib em GLua: configurações, mensagens de rede, tabelas de armazenamento, permissões, comandos, traduções e notificações com prefixo para o seu addon de Garry's Mod."
---

# O contexto do addon

```lua
local A = PLib.Get("my_addon")
```

Chame isso no topo de cada arquivo do seu addon. A mesma tabela é devolvida em todo lugar.

| Campo | O que faz | Realm |
|---|---|---|
| `A.id`, `A.name`, `A.version`, `A.prefix`, `A.manifest` | identidade | os dois |
| `A.Log.Debug/Info/Warn/Error(fmt, ...)` | logs com o nome do addon | os dois |
| `A.L(key, args, lang)` | frase traduzida do namespace do addon | os dois |
| `A.Phrases(code, table)` | adicionar frases em tempo de execução | os dois |
| `A.Key(key)` | `"my_addon." .. key` | os dois |
| `A.Notify(recipients, key, args, kind)` | notificação enviada aos jogadores, traduzida do lado deles | servidor |
| `A.Notify(key, args, kind)` | notificação local | cliente |
| `A.Config.*` | configurações `my_addon.<key>` ([Configurações](./settings)) | os dois |
| `A.Prefs.*` | preferências do jogador `<prefix>_<key>` | os dois |
| `A.Perm.Register/Has/Name` | privilégios `my_addon.<name>` | os dois |
| `A.Net.*` | mensagens de rede, requisições e streams `<prefix>.<name>` ([Rede](./networking)) | os dois |
| `A.Storage.*` | tabelas `<prefix>_<name>` ([Armazenamento](./storage)) | servidor |
| `A.Commands.Add/ChatAlias` | comandos de console e chat ([Comandos](./commands)) | os dois |
| `A.OnPlayerReady(fn(ply))` | o cliente carregou o Lua e recebeu configurações e privilégios | servidor |
| `A.Data` | dados chave-valor (pack `data`) | servidor |
| `A.Http` | requisições de saída com limite por addon (pack `http`) | servidor |
| `A.Items` | registro de itens e inventários (pack `items`) | os dois |

Tipos de notificação: `PLib.NOTIFY_INFO`, `PLib.NOTIFY_SUCCESS`, `PLib.NOTIFY_WARNING`, `PLib.NOTIFY_ERROR`.

## Jogador pronto

Uma mensagem de rede enviada a um jogador que acabou de nascer pode chegar antes do Lua dele carregar. `A.OnPlayerReady` espera o handshake do cliente (Lua carregado, configurações e privilégios recebidos): envie os dados iniciais ali.

```lua
A.OnPlayerReady(function(ply)
    A.Net.Send("init", { money = getMoney(ply) }, ply)
end)
```

## Os packs estendem o contexto

Os packs adicionam seus próprios campos (`A.Data`, `A.Http`, `A.Items`) com `PLib.Addons.Extend(fn(A, manifest))`. O seu próprio addon de biblioteca pode fazer o mesmo.
