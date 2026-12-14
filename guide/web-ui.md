---
url: https://patocheongit.github.io/p_lib/guide/web-ui.md
description: >-
  HTML interfaces in Garry's Mod with p_lib: Preact apps on GMod's Chromium,
  validated Lua bridge, strict CSP, native avatars and models in the page, dev
  server.
---

# Web UI (HTML)

Add `"web"` to `uses`. Web interfaces are Preact apps running in GMod's Chromium (version 86 on Windows, the default branch since December 2026). The p_lib runtime (Preact, signals, components, bridge) is shipped once by p_lib; your app bundle only contains your code.

## When to use it

Use HTML for rich screens: dashboards, shops, long forms, big tables. Keep HUDs, always-visible overlays and critical menus native: a page costs more per frame, and a player can disable web views (`p_lib_web_disable`). Never keep a full-screen page animating all the time.

## An app

```
my_addon/web/shop/index.jsx    source (not shipped)
my_addon/web/shop/style.css
my_addon/web/shop/dev.js       fake data for the dev server (not shipped)
```

```jsx
import { useState } from "preact/hooks";
import { mount, useStore, useT, request, Card, Stack, Button, Text, Table } from "@p_lib/web";
import "./style.css";

const T = useT("my_addon.shop");

function App() {
    const items = useStore("items", []);
    const money = useStore("money", 0);
    const [busy, setBusy] = useState(null);
    const buy = (id) => {
        setBusy(id);
        request("buy", { item: id }).finally(() => setBusy(null));
    };
    return (
        <Stack gap={3} pad={4}>
            <Text size="lg">{T("money", { n: money })}</Text>
            <Card title={T("title")}>
                {items.map((it) => (
                    <Stack dir="row" gap={2} align="center" key={it.id}>
                        <Text>{it.name}</Text>
                        <Button size="sm" loading={busy === it.id} onClick={() => buy(it.id)}>{T("buy")}</Button>
                    </Stack>
                ))}
            </Card>
        </Stack>
    );
}

mount(App);
```

## Building it

`node web/build.mjs --app my_addon/web/shop/index.jsx --id my_addon.shop --out my_addon/lua/my_addon/web --name shop` turns the app into `cl_bundle_shop_*.lua` files (split under the 64 KB limit). List the folder in your manifest: `files = { ..., "web/*", "cl_shop.lua" }`. The build refuses `innerHTML`, `eval`, network access and APIs missing in Chromium 80 (the version of the 64-bit Linux and macOS clients; Windows uses 86), and the output targets Chromium 80.

## Opening it (Lua, client)

```lua
PLib.Web.RegisterApp("my_addon.shop", { namespaces = { "my_addon" } })

local view = PLib.Web.Window("my_addon.shop", {
    title = A.L("shop.title"),
    icon = "money",
    size = { w = 0.5, h = 0.6, minW = 520, minH = 360 },
    state = PLib.Serialize.Object({ items = catalog(), money = 0 }),
    handlers = {
        buy = {
            schema = { type = "struct", fields = { item = { type = "string", maxLength = 32, pattern = "^[%w_]+$" } } },
            fn = function(view, data) return A.Net.RequestAsync("buy", data) end,
        },
    },
    fallback = function(parent, view) return buildNativeShop(parent) end,
})

view:Set("money", 120)            -- updates useStore("money") in the page
view:Emit("flash", { text = "Sold!" })
```

* `Web.Open(id, opts)` creates the view inside any panel (`parent`, `dock`); `Web.Window` puts it in a p_lib frame.
* Messages from the page are rejected unless declared with `handlers` (or `view:Handle`), schema-checked, size-limited and rate limited.
* A handler may return a value or a `PLib.Async` promise: it answers the page's `request()`.
* Lua → page updates are batched into one call per frame; several `Set` on the same path keep only the last value.
* `fallback(parent, view)` builds a native version when web views are off or unavailable (`view.reason`: `disabled`, `player`, `awesomium`, `missing`, `runtime`, `bundle`, `size`).

## In the page

| API | Use |
|---|---|
| `useStore(path, fallback)`, `store` | values sent by Lua with `view:Set`, reactive |
| `request(type, data)` → promise, `send(type, data)` | call a Lua handler |
| `useEvent(name, fn)`, `on(name, fn)` | events sent with `view:Emit` |
| `t(key, args)`, `useT(namespace)` | phrases of the namespaces you registered, plurals included |
| `useRequest(type)` | `[run, { loading, error, data }]` |
| components | `Button Card Stack Grid Text Heading Badge Empty Progress Spinner Tooltip Icon Field TextField Toggle Checkbox Slider Select Tabs Modal VirtualList Table Avatar Model SpawnIcon Chart Donut Sparkline CommandPalette` |

Styles use the `--pl-*` CSS variables generated from the active native theme, and `1rem` follows the UI scale: both kits look and size the same, and the page repaints when the player changes theme or language.

## Native things inside a page

`<Avatar steamid={...} />`, `<Model model="models/..." />` and `<SpawnIcon model="..." />` reserve a rectangle in the page; p_lib places a real native panel over it and moves it when the page scrolls.

## Security

* Content Security Policy: no network, no external scripts, images only from the game files and the hosts in `p_lib.webImageHosts`.
* The runtime removes `dangerouslySetInnerHTML`, `javascript:` URLs and string event handlers from every element; text is always escaped.
* Navigation away from the page is blocked; `SetAllowLua` stays off.
* The page only asks: the server checks everything again.

## Dev server

`node web/build.mjs --watch --serve 5173` serves your app at `http://localhost:5173/?app=shop` with live reload, real phrases, the p_lib icons and fonts, and the fake data of your `dev.js` (`devHandlers.buy = (data) => ...`, `store.set(...)`). In game, with `developer 1`, `p_lib_web_dev http://localhost:5173/` loads the app from the dev server instead of the bundle.

## Limits

A page is passed to Chromium in a URL: pages above 1400 KB never load (`size` fallback). Send large data with `view:Set` after opening, not inside the bundle.
