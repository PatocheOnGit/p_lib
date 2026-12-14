---
url: https://patocheongit.github.io/p_lib/examples/shop.md
description: >-
  Example: a Garry's Mod shop sold for DarkRP or Helix money, with items, a
  server-validated request, a Preact web page and a native Derma fallback.
---

# Web shop with inventory

A shop that sells items for the gamemode's money (DarkRP, Helix...), with a web page and a native fallback.

```lua
-- lua/p_lib_addons/market.lua
return {
    id = "market",
    version = "1.0.0",
    prefix = "mkt",
    requires = { p_lib = "^1.0" },
    uses = { "ui", "web", "items", "integrations" },
    root = "market/",
    files = { "sh_market.lua", "sv_market.lua", "web/*", "cl_market.lua" },
}
```

## Shared: items, prices, the request

```lua
-- lua/market/sh_market.lua
local A = PLib.Get("market")

A.Config.Define("prices", {
    category = "shop", type = "map",
    keys = { type = "string", maxLength = 32, pattern = "^[%w_]+$" },
    of = { type = "int", min = 0, max = 1000000 },
    maxItems = 64, default = { bread = 5, medkit = 40 }, replicated = true,
})

A.Items.Register("bread", { name = "market.items.bread", icon = "heart", stack = 10, weight = 0.3,
    Use = function(ply) ply:SetHealth(math.min(ply:GetMaxHealth(), ply:Health() + 5)) end })
A.Items.Register("medkit", { name = "market.items.medkit", icon = "medkit", stack = 3, weight = 2,
    Use = function(ply) ply:SetHealth(ply:GetMaxHealth()) end })

A.Net.RegisterRequest("buy", {
    privilege = "use",
    rate = { 5, 2 },
    fields = { { "item", "str", 32 }, { "count", "u8", { min = 1, max = 20 } } },
    reply = { { "balance", "i32" } },
})
A.Perm.Register("use", "user", "Buy in the market")
```

## Server: the server decides

```lua
-- lua/market/sv_market.lua
local A = PLib.Get("market")
local Items = PLib.Items

Items.EnablePlayerInventories()

A.Net.Answer("buy", function(ply, data)
    local price = A.Config.Get("prices")[data.item]
    local id = A.Items.Id(data.item)
    if not price or not Items.Get(id) then return false, "market.errors.unknown" end
    local inv = Items.Of(ply)
    if not inv then return false, "p_lib.items.not_ready" end
    local economy = PLib.Capability("economy", ply, "Add")
    if not economy then return false, "market.errors.no_economy" end
    local cost = price * data.count
    if economy.Get(ply) < cost then return false, "market.errors.no_money" end
    if inv:Room(id) < data.count then return false, "market.errors.no_room" end
    economy.Add(ply, -cost)
    inv:Add(id, data.count)
    return true, { balance = economy.Get(ply) }
end)
```

## Client: web page, native fallback

```lua
-- lua/market/cl_market.lua
local A = PLib.Get("market")
local Web, Items = PLib.Web, PLib.Items

Web.RegisterApp("market.shop", { namespaces = { "market" } })

local function catalog()
    local out = {}
    for item, price in pairs(A.Config.Get("prices")) do
        out[#out + 1] = { id = item, name = Items.Name(A.Items.Id(item), { n = 1 }), price = PLib.Format.Money(price) }
    end
    return out
end

local function nativeShop(parent)
    local list = vgui.Create("PLib.Table", parent)
    list:Dock(FILL)
    list:SetColumns({ { key = "name", label = A.L("shop.item") }, { key = "price", label = A.L("shop.price") } })
    list:SetRows(catalog())
    list.OnRowClick = function(_, row) A.Net.RequestAsync("buy", { item = row.id, count = 1 }) end
    return list
end

A.Commands.Add("open", {
    realm = "client",
    privilege = "use",
    help = "commands.open",
    run = function()
        Web.Window("market.shop", {
            title = A.L("shop.title"),
            icon = "money",
            state = PLib.Serialize.Object({ catalog = catalog() }),
            handlers = {
                buy = {
                    schema = { type = "struct", fields = { item = { type = "string", maxLength = 32, pattern = "^[%w_]+$" }, count = { type = "int", min = 1, max = 20 } } },
                    fn = function(_, data)
                        return A.Net.RequestAsync("buy", data):Then(function(r) return { money = PLib.Format.Money(r.balance) } end)
                    end,
                },
            },
            fallback = nativeShop,
        })
    end,
})
```

## The page

```jsx
// market/web/shop/index.jsx  →  node web/build.mjs --app market/web/shop/index.jsx --id market.shop --out market/lua/market/web --name shop
import { useState } from "preact/hooks";
import { mount, useStore, useT, t, request, Card, Stack, Text, Button, Badge } from "@p_lib/web";

const T = useT("market.shop");

function Shop() {
    const catalog = useStore("catalog", []);
    const [money, setMoney] = useState(null);
    const [error, setError] = useState(null);
    const buy = (item) => request("buy", { item, count: 1 }).then((r) => { setMoney(r.money); setError(null); }, (e) => setError(t(e.message)));
    return (
        <Stack gap={3} pad={4}>
            {money && <Badge tone="success">{money}</Badge>}
            {error && <Text tone="danger">{error}</Text>}
            {catalog.map((it) => (
                <Card key={it.id} title={it.name} actions={<Button size="sm" icon="plus" onClick={() => buy(it.id)}>{T("buy")}</Button>}>
                    <Text tone="muted">{it.price}</Text>
                </Card>
            ))}
        </Stack>
    );
}

mount(Shop);
```

The error keys returned by the server (`market.errors.no_money`) are translated in the page with `t()`, in the player's language.
