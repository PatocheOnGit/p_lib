---
description: "Referência do manifesto de addon do p_lib para Garry's Mod: id, versão, dependências e faixas semver, módulos, conteúdo da Oficina, arquivos e pastas drop-in."
---

# Manifesto

Um arquivo por addon, `lua/p_lib_addons/<id>.lua`, que devolve uma tabela.

```lua
return {
    id = "my_addon",
    name = "My addon",
    version = "1.2.0",
    prefix = "mad",
    command = "my_addon",
    requires = { p_lib = "^1.0", other_addon = "^2.0" },
    after = { "vigil?" },
    uses = { "ui", "web", "items" },
    content = { "self" },
    root = "my_addon/",
    files = { "sh_settings.lua", "sv_logic.lua", "cl_ui.lua", "web/*", "tests/*" },
    dropins = { "my_addon_ext/" },
}
```

| Campo | Obrigatório | Significado |
|---|---|---|
| `id` | sim | `[a-zA-Z][a-zA-Z0-9_]*`, no máximo 32 caracteres, único; `p_lib` é reservado |
| `version` | sim | `x.y.z` |
| `root` | sim | pasta dentro de `lua/`, terminando em `/` |
| `name` | | nome exibido (logs, menu) ; por padrão o id |
| `prefix` | | prefixo curto para mensagens de rede, convars e tabelas ; por padrão o id, no máximo 16 caracteres |
| `command` | | comando de console do addon ; por padrão o id |
| `requires` | | `{ p_lib = faixa, other_id = faixa }` ; o addon é pulado se uma dependência faltar, falhar ou for antiga demais |
| `after` | | ordem suave: carregar depois destes addons se existirem (`?` marca como opcional) |
| `uses` | | módulos e packs opcionais do p_lib (veja [Conceitos principais](./concepts#modules-and-packs)) |
| `content` | | itens da Oficina enviados aos jogadores: ids, ou `"self"` para o item do próprio addon (encontrado automaticamente) |
| `files` | | arquivos a carregar em ordem, relativos a `root` ; `folder/*` carrega uma pasta em ordem alfabética |
| `dropins` | | pastas dentro de `lua/` que outros addons podem preencher, carregadas depois de `files` |

## Faixas de versão

| Faixa | Aceita |
|---|---|
| `^1.2` | 1.2.0 ou mais, abaixo de 2.0.0 (em 0.x: mesma minor) |
| `~1.2.0` | 1.2.x |
| `>=1.2` | 1.2.0 ou mais |
| `1.2.3` | exatamente 1.2.3 |
| `*` | qualquer uma |

## Arquivos de idioma

Os arquivos `lua/<root>lang/<código>.lua` são carregados antes de `files` no namespace do addon. Veja [Traduções](./i18n).

## Uma mensagem clara quando falta o p_lib

Copie o autorun de 10 linhas do Lab para `lua/autorun/<id>_check.lua`: ele mostra uma mensagem (e avisa os superadmins) quando o p_lib não está instalado ou recusou carregar o addon.

```lua
hook.Add("InitPostEntity", "my_addon.check", function()
    if PLib and PLib.Get and PLib.Get("my_addon") then return end
    local text = PLib and "My addon did not load: type p_lib status in the server console" or "My addon needs the p_lib addon"
    MsgC(Color(255, 90, 90), "[My addon] ", Color(255, 255, 255), text, "\n")
end)
```
