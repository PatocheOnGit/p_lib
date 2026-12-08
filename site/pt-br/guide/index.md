---
description: "p_lib é uma biblioteca Lua de código aberto para addons de Garry's Mod (GMod): carregador, rede segura, configurações, traduções, armazenamento, ferramentas de gameplay, kits de interface nativa e HTML."
---

# O que é o p_lib

O p_lib é uma biblioteca para addons de Garry's Mod. Todo addon acaba reescrevendo o mesmo encanamento: carregar arquivos na ordem certa, mensagens de rede que trapaceiros não conseguem abusar, configurações salvas e enviadas aos jogadores, traduções, permissões, uma camada de banco de dados, comandos de console. O p_lib faz isso uma vez, com testes, e dá a cada addon um **contexto** pronto onde tudo já tem o nome do addon como prefixo.

Por cima desse encanamento ele traz:

- um **kit de ferramentas** de funções puras (matemática e easings, vetores, geometria, cores, formatos, durações, estruturas de dados, promises, busca aproximada, aleatório com semente, curvas de progressão), testadas fora do jogo;
- **ferramentas de mundo e gameplay**: traces, consultas espaciais, zonas, estado por jogador com regras de visibilidade, teclas configuráveis e segurar para interagir, relógio sincronizado, textos e marcadores 3D2D, trajetos de câmera, efeitos;
- um **kit de interface nativa** (Derma) e um **kit de interface HTML** (Preact no Chromium do GMod) que compartilham um tema, uma escala e um conjunto de ícones;
- **packs** opcionais: itens e inventários, integrações com gamemodes e addons (DarkRP, Helix, veículos, mods de admin), bases de armas e entidades, telas web em entidades, HTTP de saída.

## Como funciona, numa imagem

```
your_addon/
├─ lua/p_lib_addons/your_addon.lua   manifesto: arquivos, dependências, módulos usados
└─ lua/your_addon/                   seu código, realm pelo prefixo do arquivo (sh_, sv_, cl_)
```

O p_lib encontra todos os manifestos, ordena os addons pelas dependências, carrega só os módulos pedidos e depois carrega cada addon com um contexto:

```lua
local A = PLib.Get("your_addon")

A.Config.Define("price", { type = "int", default = 50, min = 0, max = 10000, replicated = true })
A.Net.Register("buy", { dir = "toServer", privilege = "use", rate = { 3, 1 }, fields = { { "item", "str", 32 } } })
A.Commands.Add("give", { privilege = "admin", args = { { "target", "player" } }, run = function(ctx, args) ... end })
print(A.L("shop.title"))
```

## O addon modelo

O repositório contém o **p_lib Lab**, um addon que usa todas as partes da biblioteca, roda todos os testes dentro do jogo e mostra todos os componentes. Na dúvida, veja como o lab faz: [`p_lib_lab/`](https://github.com/PatocheOnGit/p_lib/tree/main/p_lib_lab).

::: info Não é o mesmo PLib
O p_lib do PatocheOnGit não tem relação com o [PLib da Pika Software](https://github.com/Pika-Software/plib), uma biblioteca mais antiga de Garry's Mod arquivada em 2023.
:::

## Próximos passos

- Você tem um servidor: [Instalação](./install).
- Você escreve um addon: [Seu primeiro addon](./first-addon), depois [Conceitos principais](./concepts).
- Procurando uma função: [Referência da API](/api/).
