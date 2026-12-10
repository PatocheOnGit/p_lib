---
description: "Instale o p_lib num servidor de Garry's Mod: item da Oficina, comandos, permissões com mods de admin CAMI, armazenamento SQLite ou MySQL, menu de configurações."
---

# Instalação (donos de servidor)

O p_lib não faz nada sozinho: você o instala porque um addon precisa dele.

## Num servidor

1. Adicione o [item **p_lib** da Oficina](https://steamcommunity.com/sharedfiles/filedetails/?id=3851389983) à coleção do seu servidor (ou copie a pasta `p_lib` para `garrysmod/addons/`).
2. Adicione do mesmo jeito os addons feitos com o p_lib.
3. Reinicie o servidor. O console mostra:

```
[p_lib] v1.2.2 loaded in 65.0 ms (1 addon)
```

O p_lib envia o próprio item da Oficina aos jogadores (fontes e ícones) com `resource.AddWorkshop`. Instalado pela Oficina, ele encontra sozinho o id do item; com uma cópia local, informe o id: `p_lib config p_lib.workshopId "123456789"`.

::: warning Uma só cópia
Não instale o p_lib duas vezes (item da Oficina e pasta, ou duas versões). O p_lib detecta isso e avisa no console, aos superadmins e em `p_lib status`.
:::

::: tip Experimente
O [p_lib Lab](https://steamcommunity.com/sharedfiles/filedetails/?id=3851393586) mostra todos os componentes e roda todos os testes dentro do jogo. O [p_chat](https://steamcommunity.com/sharedfiles/filedetails/?id=3851692689), um chat completo, é o primeiro addon feito com o p_lib.
:::

## Comandos úteis

| Comando | O que faz |
|---|---|
| `p_lib status` | addons, versões, estado do carregamento, driver de armazenamento |
| `p_lib menu` ou `!plib` no chat | menu de configurações: suas preferências e as configurações do servidor de cada addon que você pode alterar |
| `p_lib palette` | paleta de comandos (associe uma tecla ou defina `p_lib_palette_key`) |
| `p_lib config <chave> <JSON>` | alterar uma configuração pelo console |
| `p_lib config_export <addon>` / `config_import <addon>` | salvar ou restaurar as configurações de um addon em `data/p_lib/exports/` |
| `p_lib integrations` | gamemodes e addons detectados (DarkRP, ULX, veículos...) |
| `p_lib boot` | tempo de carregamento por fase e arquivos mais lentos |

A lista completa está na [referência de comandos](/reference/commands).

## Permissões

Quando um mod de admin compatível com CAMI está instalado (ULX, SAM, sAdmin, xAdmin, FAdmin do DarkRP), o p_lib registra nele os seus privilégios: conceda-os como qualquer outro. Sem CAMI, o p_lib usa os grupos (`user`, `admin`, `superadmin`) e a configuração `p_lib.permissionOverrides`.

Todo addon ganha um privilégio `<addon>.config` (superadmin por padrão) para alterar as configurações do servidor.

## Banco de dados

Por padrão, o p_lib guarda os dados no banco SQLite do servidor. Para usar MySQL (módulo MySQLOO necessário), crie `garrysmod/data/p_lib/database.json`:

```json
{ "driver": "mysql", "host": "127.0.0.1", "port": 3306, "user": "gmod", "password": "...", "database": "gmod" }
```

As tabelas são criadas e as novas colunas adicionadas automaticamente. Instale a versão do MySQLOO que corresponde ao servidor: o GMod roda em 64 bits por padrão, então normalmente é `gmsv_mysqloo_win64.dll` ou `gmsv_mysqloo_linux64.dll`. `p_lib status` mostra a plataforma, e o console diz qual arquivo falta.

## Mundo exterior

Tudo o que sai do jogo vem **desligado por padrão**:

- requisições HTTP de saída (`p_lib.httpEnabled`, hosts permitidos em `p_lib.httpHosts`);
- download de imagens pelos jogadores (`p_lib.imageHosts`);
- streams de áudio (`p_lib.audioDomains`).
