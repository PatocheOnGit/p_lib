---
url: https://patocheongit.github.io/p_lib/guide/charts-palette.md
description: >-
  Charts (line, area, bar, donut) and a fuzzy command palette for Garry's Mod
  interfaces, in native Derma and in HTML with p_lib.
---

# Charts and command palette

## Charts

Both kits draw the same charts with the same scale (round steps from `PLib.Math.NiceScale`).

Native:

```lua
local chart = vgui.Create("PLib.Chart", parent)
chart:Dock(FILL)
chart:SetKind("area")                       -- line, area, bar, donut
chart:SetSeries({
    { name = "FPS", values = { 60, 58, 61, 45, 59 } },
    { name = "Target", values = { 60, 60, 60, 60, 60 }, color = "warning" },
})
chart:SetLabels({ "-4s", "-3s", "-2s", "-1s", "now" })
chart:SetFormat(function(v) return v .. " fps" end)
```

Hovering shows the values under the cursor. A donut uses the first series and the labels.

Web:

```jsx
import { Chart, Donut, Sparkline } from "@p_lib/web";

<Chart kind="bar" series={[{ name: "Ping", values: pings, tone: "info" }]} labels={names} height={11} />
<Donut slices={[{ label: "Apples", value: 3 }, { label: "Gems", value: 2 }]} />
<Sparkline values={fps} tone="success" />
```

Charts are SVG, scale with the page and use the theme colors.

## Command palette

`p_lib palette` opens a search box over every command the player may run without arguments, plus entries registered by addons. Players bind a key to it (`bind f6 "p_lib palette"`) or set the `p_lib_palette_key` preference.

```lua
PLib.UI.Palette.Register("my_addon.shop", {
    label = function() return A.L("shop.open") end,
    hint = "Opens the shop",
    icon = "money",
    keywords = "buy sell store",
    visible = function() return A.Perm.Has(LocalPlayer(), "use") end,
    run = function() openShop() end,
})
```

Search is fuzzy (letters in order, word starts weigh more, accents ignored).

In a web app:

```jsx
import { CommandPalette, useHotkey } from "@p_lib/web";

const [open, setOpen] = useState(false);
useHotkey("ctrl+k", () => setOpen((v) => !v));

<CommandPalette open={open} items={[{ id: "go:shop", label: "Go to the shop", icon: "money", run: () => setTab("shop") }]}
    onRun={(item) => item.run()} onClose={() => setOpen(false)} placeholder={t("p_lib.ui.palette_placeholder")} />
```
