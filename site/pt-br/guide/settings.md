---
description: "Configurações do servidor, preferências dos jogadores e permissões no Garry's Mod com o p_lib: schemas, replicação, menu de configurações, privilégios CAMI, integração com mods de admin."
---

# Configurações, preferências, permissões

## Configurações do servidor

```lua
A.Config.Define("price", { category = "shop", type = "int", default = 50, min = 0, max = 100000, replicated = true })
A.Config.Define("currency", { category = "shop", type = "string", maxLength = 8, default = "$", replicated = true })
A.Config.Define("mode", { category = "shop", type = "enum", values = { "normal", "sale" }, default = "normal" })
A.Config.Define("banned", { category = "shop", type = "list", of = { type = "string", maxLength = 32 }, maxItems = 64, default = {} })
A.Config.Define("accent", { category = "look", type = "color", default = Color(79, 140, 255), replicated = true })

local price = A.Config.Get("price")
A.Config.OnChanged("price", "my_addon.cache", function(value, before) rebuildPrices() end)
```

- **O servidor é a fonte da verdade.** Os valores ficam salvos no banco e sobrevivem às reinicializações.
- `replicated = true` envia o valor a todos os jogadores; as outras configurações só vão para os jogadores que podem editá-las.
- `secret = true` (senhas, tokens, webhooks): o valor nunca aparece nos logs nem é enviado aos jogadores, e o menu só permite substituí-lo. Configurações de texto cujo nome contém `password`, `token`, `secret`, `webhook` ou `apikey` também ficam ocultas nos logs.
- Todo valor passa pelo seu schema: um valor inválido vindo de um comando, do menu ou de uma importação é recusado.
- Prioridade: valor salvo no banco, depois `A.Config.Override(key, value)` no seu código, depois o padrão.
- Os donos de servidor alteram as configurações no menu (`p_lib menu`) ou com `p_lib config my_addon.price 75`. É preciso o privilégio `my_addon.config`.

Dê um nome a cada configuração nos seus arquivos de idioma em `config.<key>`; o menu mostra o nome no idioma do jogador. Extras opcionais, mostrados quando existem:

- `config.<key>.desc`: uma descrição embaixo do nome;
- `config.<key>.<valor>`: o nome de cada opção de uma configuração `enum`;
- `config.category.<categoria>`: o título de cada categoria (o campo `category` da configuração, `general` por padrão).

```lua
-- lua/my_addon/lang/pt-br.lua
return {
    config = {
        mode = { [""] = "Modo", desc = "Como os pedidos são processados.", fast = "Rápido", safe = "Seguro" },
        category = { orders = "Pedidos" },
    },
}
```

`[""]` é o nome do próprio grupo: `mode = { [""] = "Modo", desc = "..." }` gera `config.mode` e `config.mode.desc`.

Descrições, nomes de opções, títulos de categoria e `[""]` precisam do p_lib 1.2 (`requires = { p_lib = "^1.2" }`); versões anteriores só mostram o nome.

### Tipos de schema {#schema-types}

| Tipo | Opções |
|---|---|
| `bool` | |
| `int`, `number` | `min`, `max` |
| `string` | `maxLength`, `minLength`, `pattern` (padrão Lua), `raw` (sem limpeza de caracteres de controle) |
| `enum` | `values` |
| `list` | `of` (schema dos itens), `maxItems`, `minItems`, `unique` |
| `map` | `keys` (schema das chaves), `of` (schema dos valores), `maxItems` |
| `struct` | `fields = { name = schema }` ; os campos podem ter `default` ou `optional = true` ; campos desconhecidos são recusados |
| `color` | `Color(r, g, b, a)` |
| `steamid` | SteamID ou SteamID64, guardado como SteamID64 |
| `vector` | `Vector` |

Os mesmos schemas validam campos de rede, mensagens web, dados de itens e valores guardados: `PLib.Schema.Check(def, value)` devolve `ok, normalized`.

## Preferências dos jogadores

```lua
A.Prefs.Define("compact", { type = "bool", default = false, help = "My addon: compact list" })
A.Prefs.Define("volume", { type = "number", default = 0.8, min = 0, max = 1, help = "My addon: volume" })

if A.Prefs.Get("compact") then ... end
```

As preferências são convars de cliente (`mad_compact`), salvas pelo jogo, validadas pelo schema e listadas no menu em "Minhas preferências". `userinfo = true` deixa o servidor lê-las (`ply:GetInfoNum`).

Os jogadores veem o nome do seu addon como título, depois um nome e uma descrição para cada preferência, tirados dos seus arquivos de idioma: `prefs.<key>`, `prefs.<key>.desc` e `prefs.<key>.<valor>` para as opções de um `enum` (um valor vazio aparece como "Padrão do servidor"). Sem eles, o menu usa o `help`. Campos opcionais:

| Campo | Efeito |
|---|---|
| `widget = "percent"` | controle deslizante em porcentagem (volumes, opacidade) ; `step` define o passo |
| `widget = "key"` | escolha de tecla: clique, pressione uma tecla; o botão direito a remove |
| `widget = "language"` / `"theme"` | lista dos idiomas ou temas disponíveis, mais "Padrão do servidor" |
| `order` | posição no grupo (menor primeiro) |
| `visible = function() ... end` | só aparece quando a função devolve true (por exemplo, quando uma configuração do servidor permite) |
| `hidden = true` | nunca aparece (valores internos, como a posição salva de uma janela) |
| `advanced = true` | só aparece com `developer 1` |

O nome técnico da convar não é mostrado aos jogadores. Esses campos e frases precisam do p_lib 1.2; versões anteriores os ignoram.

## Permissões

```lua
A.Perm.Register("sell", "admin", "Sell items to other players")   -- rank padrão: user, admin ou superadmin

if A.Perm.Has(ply, "sell") then ... end
```

- Com um mod de admin compatível com CAMI, o privilégio `my_addon.sell` é registrado nele e concedido como qualquer outro.
- Sem CAMI vale o rank padrão, e `p_lib.permissionOverrides` o altera (`{ "my_addon.sell": "superadmin" }`).
- Resposta desconhecida significa **não**. No cliente, `PLib.Perm.Has(LocalPlayer(), name)` usa os privilégios enviados pelo servidor.
- Os privilégios nas definições de rede e nos comandos são escritos curtos (`privilege = "sell"`) e recebem o prefixo automaticamente.
