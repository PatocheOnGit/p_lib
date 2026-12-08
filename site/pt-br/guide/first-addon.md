---
description: "Tutorial passo a passo: crie seu primeiro addon de Garry's Mod com o p_lib, com manifesto, traduções, uma configuração, um comando de console, uma requisição de rede e uma janela."
---

# Seu primeiro addon

Vamos criar o `greeter`: uma configuração, uma mensagem traduzida, um comando de console, uma requisição de rede e uma janelinha. Umas 60 linhas.

## 1. Arquivos

```
greeter/
├─ addon.json
├─ lua/p_lib_addons/greeter.lua
└─ lua/greeter/
   ├─ lang/en.lua
   ├─ lang/pt-br.lua
   ├─ sh_greeter.lua
   ├─ sv_greeter.lua
   └─ cl_greeter.lua
```

O prefixo de um arquivo decide onde ele roda: `sv_` no servidor, `cl_` nos clientes (o p_lib envia), `sh_` nos dois. Os arquivos de idioma são carregados automaticamente.

## 2. Manifesto

```lua
-- lua/p_lib_addons/greeter.lua
return {
    id = "greeter",
    name = "Greeter",
    version = "1.0.0",
    prefix = "greet",                -- mensagens de rede greet.*, convars greet_*, tabelas greet_*
    requires = { p_lib = "^1.0" },
    uses = { "ui" },                 -- queremos o kit de interface nativa
    root = "greeter/",
    files = { "sh_greeter.lua", "sv_greeter.lua", "cl_greeter.lua" },
}
```

## 3. Traduções

```lua
-- lua/greeter/lang/en.lua
return {
    welcome = "Welcome {name}, {n} players are online",
    stats = { one = "You have been greeted {n} time", other = "You have been greeted {n} times" },
    title = "Greeter",
    config = { message = "Show the welcome message" },
    commands = { stats = "Show how many times you were greeted" },
}
```

```lua
-- lua/greeter/lang/pt-br.lua
return {
    welcome = "Bem-vindo {name}, {n} jogadores estão online",
    stats = { one = "Você foi recebido {n} vez", other = "Você foi recebido {n} vezes" },
    title = "Boas-vindas",
    config = { message = "Mostrar a mensagem de boas-vindas" },
    commands = { stats = "Ver quantas vezes você foi recebido" },
}
```

## 4. Código compartilhado

```lua
-- lua/greeter/sh_greeter.lua
local A = PLib.Get("greeter")

A.Config.Define("message", { category = "general", type = "bool", default = true, replicated = true })
A.Perm.Register("use", "user", "Use the greeter")

A.Net.RegisterRequest("stats", {
    privilege = "use",
    rate = { 3, 1 },
    reply = { { "count", "u16" } },
})
```

## 5. Servidor

```lua
-- lua/greeter/sv_greeter.lua
local A = PLib.Get("greeter")

A.Storage.Define("visits", {
    columns = { { "steamid", "text", primary = true, size = 20 }, { "count", "integer", default = 0 } },
})

local counts = {}

A.OnPlayerReady(function(ply)
    local sid = ply:SteamID64()
    A.Storage.First("visits", { steamid = sid }, function(row)
        counts[sid] = (row and row.count or 0) + 1
        A.Storage.Upsert("visits", { steamid = sid, count = counts[sid] }, { "steamid" })
        if A.Config.Get("message") then
            A.Notify(ply, "welcome", { name = ply:Nick(), n = player.GetCount() }, PLib.NOTIFY_SUCCESS)
        end
    end)
end)

A.Net.Answer("stats", function(ply)
    return true, { count = counts[ply:SteamID64()] or 0 }
end)
```

O jogador só recebe uma chave e argumentos; o texto é traduzido do lado dele, no idioma dele.

## 6. Cliente

```lua
-- lua/greeter/cl_greeter.lua
local A = PLib.Get("greeter")
local UI = PLib.UI

local function open(count)
    local frame = UI.Frame(A.L("title"), { w = 0.25, h = 0.2, minW = 320, minH = 160 })
    UI.Label(frame:GetBody(), A.L("stats", { n = count }), "lg"):Dock(TOP)
    frame:Open()
end

A.Commands.Add("stats", {
    realm = "client",
    privilege = "use",
    help = "commands.stats",
    run = function()
        A.Net.RequestAsync("stats"):Then(function(reply) open(reply.count) end)
    end,
})
```

Digite `greeter stats` no console. A requisição tem limite de taxa e é verificada contra o privilégio `greeter.use` antes de chegar ao `Answer`.

## 7. O que você ganhou de graça

- `greeter.message` aparece no menu de configurações (`p_lib menu`) para os superadmins, com o nome traduzido.
- `greeter help` lista os comandos com a ajuda traduzida.
- Um jogador que floodar `greet.stats` é bloqueado e contado (`p_lib netstats`).
- Se o p_lib faltar ou for antigo demais, o addon não carrega e o motivo aparece no console.

## 8. Autocompletar no VS Code

Com a extensão Lua Language Server (`sumneko.lua`), adicione as definições do p_lib ao `.luarc.json` do seu addon:

```json
{ "workspace.library": ["caminho/para/p_lib/luals/library"] }
```

A pasta `luals` está no [repositório](https://github.com/PatocheOnGit/p_lib/tree/main/luals). Você ganha autocompletar, documentação e verificação de tipos para `PLib.*` e para o contexto `A.*`: `A.Confg` ou `A.Config.Define(42, ...)` ficam sublinhados.

Continue com [Conceitos principais](./concepts) ou leia o [Lab](https://github.com/PatocheOnGit/p_lib/tree/main/p_lib_lab) para ver um addon completo.
