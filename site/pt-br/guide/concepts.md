---
description: "Como o p_lib funciona no Garry's Mod: manifestos em vez de autorun, ordem de carregamento, realms pelos prefixos de arquivo, contextos de addon com prefixo, módulos, packs e builds de release."
---

# Conceitos principais

## O p_lib carrega os addons

O Garry's Mod roda os arquivos de `lua/autorun/` numa ordem que você não controla, então um addon pode rodar antes da biblioteca de que precisa. O p_lib elimina o problema: um addon **não tem autorun de carregamento**, só um manifesto em `lua/p_lib_addons/`. Na inicialização o p_lib:

1. carrega seu kernel e seus serviços;
2. lê todos os manifestos, valida cada um e confere as faixas de versão;
3. ordena os addons pelas dependências (`requires`, `after`); um ciclo só desativa os addons envolvidos;
4. carrega os módulos opcionais que pelo menos um addon pediu em `uses`;
5. carrega cada addon: seus arquivos de idioma, depois seus `files` na ordem, depois as pastas `dropins` que outros addons preencheram.

Um addon que falha fica isolado: o erro aparece, os addons que dependem dele são pulados e os outros carregam normalmente. `p_lib status` mostra o estado de cada addon e o motivo de qualquer falha; os superadmins são avisados no jogo.

## O realm vem do nome do arquivo

| Prefixo | Roda em | Enviado aos clientes |
|---|---|---|
| `sv_` | servidor | não |
| `cl_` | cliente | sim |
| `sh_` (ou sem prefixo) | os dois | sim |

`tests/*` ou `lang/*` em `files` carrega uma pasta inteira em ordem alfabética.

## O contexto

`PLib.Get(id)` devolve o contexto do addon. Tudo nele já tem prefixo:

| Você escreve | Vira |
|---|---|
| `A.Config.Define("price", ...)` | configuração `my_addon.price` |
| `A.Net.Register("buy", ...)` | mensagem de rede `mad.buy` (prefixo `mad`) |
| `A.Prefs.Define("compact", ...)` | convar de cliente `mad_compact` |
| `A.Storage.Define("orders", ...)` | tabela `mad_orders` |
| `A.Perm.Register("sell", ...)` | privilégio `my_addon.sell` |
| `A.L("shop.title")` | frase `my_addon.shop.title` no idioma do jogador |

Dois addons nunca entram em conflito, e você nunca esquece um prefixo. Veja [O contexto do addon](./context).

## Módulos e packs {#modules-and-packs}

O kernel, os serviços e o kit de ferramentas são sempre carregados. O resto só é carregado se um addon o listar em `uses`:

| Nome | Conteúdo |
|---|---|
| `dev` | suítes de teste e benchmarks |
| `ui` | kit de interface nativa |
| `web` | kit de interface HTML |
| `world` | traces, zonas, estado dos jogadores, entrada, relógio, chat, áudio, 3D2D, câmera, efeitos |
| `integrations` | adaptadores de gamemodes e addons por trás de capacidades |
| `http` | requisições de saída (servidor) e download de imagens (cliente) |
| `data` | armazenamento chave-valor, arquivos JSON seguros, exportação de configurações |
| `items` | registro de itens e inventários |
| `bases` | bases de armas e entidades |
| `screens` | apps web desenhados em entidades (carrega `web`) |

## Quem decide é o servidor

Os clientes só enviam intenções. Toda mensagem de um cliente é decodificada com um schema fixo, tem o tamanho verificado, passa por limite de taxa e é verificada contra um privilégio antes do seu handler rodar; o seu handler ainda confere os fatos (o jogador tem o dinheiro, a entidade está perto). As páginas web seguem a mesma regra: um botão na página envia uma requisição, um handler Lua a valida e o servidor decide. Veja [Regras de segurança](/guide/security).

## Builds de release

Uma cópia de desenvolvimento mantém um arquivo por módulo, o que facilita o trabalho. Um build de release junta o Lua de um addon em poucos arquivos: o servidor carrega o p_lib e o Lab em cerca de 65 ms em vez de 500 ms, porque o Garry's Mod paga um custo fixo por arquivo enviado e compilado. Instalar um release e uma cópia de desenvolvimento juntos é detectado e avisado.
