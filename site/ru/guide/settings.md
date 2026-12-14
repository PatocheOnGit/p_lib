---
description: "Серверные настройки, предпочтения игроков и права в Garry's Mod с p_lib: схемы, репликация, меню настроек, привилегии CAMI, интеграция с админ-модами."
---

# Настройки, предпочтения, права

## Серверные настройки

```lua
A.Config.Define("price", { category = "shop", type = "int", default = 50, min = 0, max = 100000, replicated = true })
A.Config.Define("currency", { category = "shop", type = "string", maxLength = 8, default = "$", replicated = true })
A.Config.Define("mode", { category = "shop", type = "enum", values = { "normal", "sale" }, default = "normal" })
A.Config.Define("banned", { category = "shop", type = "list", of = { type = "string", maxLength = 32 }, maxItems = 64, default = {} })
A.Config.Define("accent", { category = "look", type = "color", default = Color(79, 140, 255), replicated = true })

local price = A.Config.Get("price")
A.Config.OnChanged("price", "my_addon.cache", function(value, before) rebuildPrices() end)
```

- **Источник истины: сервер.** Значения сохраняются в базе и переживают перезапуски.
- `replicated = true` отправляет значение всем игрокам; остальные настройки получают только игроки, которым разрешено их менять.
- `secret = true` (пароли, токены, вебхуки): значение никогда не пишется в логи и не отправляется игрокам, а меню позволяет только заменить его. Текстовые настройки, в названии которых есть `password`, `token`, `secret`, `webhook` или `apikey`, тоже скрыты в логах.
- Каждое значение проходит через свою схему: неверное значение из команды, меню или импорта отклоняется.
- Приоритет: значение, сохранённое в базе, затем `A.Config.Override(key, value)` из вашего кода, затем значение по умолчанию.
- Владельцы серверов меняют настройки в меню (`p_lib menu`) или командой `p_lib config my_addon.price 75`. Нужна привилегия `my_addon.config`.

Подпишите каждую настройку в файлах языков под `config.<key>`; меню покажет название на языке игрока. Необязательные дополнения, показываются, если есть:

- `config.<key>.desc`: описание под названием;
- `config.<key>.<значение>`: название каждого варианта настройки `enum`;
- `config.category.<категория>`: заголовок каждой категории (поле `category` настройки, по умолчанию `general`).

```lua
-- lua/my_addon/lang/ru.lua
return {
    config = {
        mode = { [""] = "Режим", desc = "Как обрабатываются заказы.", fast = "Быстрый", safe = "Надёжный" },
        category = { orders = "Заказы" },
    },
}
```

`[""]` задаёт название самой группы: `mode = { [""] = "Режим", desc = "..." }` даёт `config.mode` и `config.mode.desc`.

Описаниям, названиям вариантов, заголовкам категорий и `[""]` нужен p_lib 1.2 (`requires = { p_lib = "^1.2" }`); более старые версии показывают только название.

### Типы схем {#schema-types}

| Тип | Параметры |
|---|---|
| `bool` | |
| `int`, `number` | `min`, `max` |
| `string` | `maxLength`, `minLength`, `pattern` (шаблон Lua), `raw` (без очистки управляющих символов) |
| `enum` | `values` |
| `list` | `of` (схема элемента), `maxItems`, `minItems`, `unique` |
| `map` | `keys` (схема ключа), `of` (схема значения), `maxItems` |
| `struct` | `fields = { name = schema }` ; у полей может быть `default` или `optional = true` ; неизвестные поля отклоняются |
| `color` | `Color(r, g, b, a)` |
| `steamid` | SteamID или SteamID64, хранится как SteamID64 |
| `vector` | `Vector` |

Те же схемы проверяют сетевые поля, веб-сообщения, данные предметов и сохранённые значения: `PLib.Schema.Check(def, value)` возвращает `ok, normalized`.

## Предпочтения игроков

```lua
A.Prefs.Define("compact", { type = "bool", default = false, help = "My addon: compact list" })
A.Prefs.Define("volume", { type = "number", default = 0.8, min = 0, max = 1, help = "My addon: volume" })

if A.Prefs.Get("compact") then ... end
```

Предпочтения являются клиентскими convars (`mad_compact`), их сохраняет игра, они проверяются своей схемой и показываются в меню в разделе «Мои настройки». `userinfo = true` позволяет серверу их читать (`ply:GetInfoNum`).

Игроки видят имя вашего аддона как заголовок, затем название и описание каждого предпочтения из ваших файлов языков: `prefs.<key>`, `prefs.<key>.desc` и `prefs.<key>.<значение>` для вариантов `enum` (пустое значение показывается как «Как на сервере»). Без них меню берёт `help`. Необязательные поля:

| Поле | Эффект |
|---|---|
| `widget = "percent"` | ползунок в процентах (громкость, прозрачность) ; `step` задаёт шаг |
| `widget = "key"` | выбор клавиши: щелчок, затем нажатие клавиши; правый клик убирает её |
| `widget = "language"` / `"theme"` | список доступных языков или тем плюс «Как на сервере» |
| `order` | позиция в группе (меньшее значение выше) |
| `visible = function() ... end` | показывается, только если функция возвращает true (например, когда это разрешает серверная настройка) |
| `hidden = true` | никогда не показывается (внутренние значения, например сохранённое положение окна) |
| `advanced = true` | показывается только при `developer 1` |

Техническое имя convar игрокам не показывается. Этим полям и фразам нужен p_lib 1.2; более старые версии их игнорируют.

## Права

```lua
A.Perm.Register("sell", "admin", "Sell items to other players")   -- ранг по умолчанию: user, admin или superadmin

if A.Perm.Has(ply, "sell") then ... end
```

- С админ-модом, поддерживающим CAMI, привилегия `my_addon.sell` регистрируется там и выдаётся как любая другая.
- Без CAMI действует ранг по умолчанию, а `p_lib.permissionOverrides` его меняет (`{ "my_addon.sell": "superadmin" }`).
- Неизвестный ответ означает **нет**. На клиенте `PLib.Perm.Has(LocalPlayer(), name)` использует привилегии, присланные сервером.
- Привилегии в сетевых определениях и командах пишутся коротко (`privilege = "sell"`), префикс добавляется за вас.
