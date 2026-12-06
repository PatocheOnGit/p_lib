---
description: "Graphiques (courbe, aire, barres, anneau) et palette de commandes à recherche floue pour les interfaces Garry's Mod, en Derma natif et en HTML avec p_lib."
---

# Graphiques et palette de commandes

## Graphiques

Les deux kits dessinent les mêmes graphiques avec la même échelle (pas arrondis calculés par `PLib.Math.NiceScale`).

Natif :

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

Le survol affiche les valeurs sous le curseur. Un anneau (donut) utilise la première série et les libellés.

Web :

```jsx
import { Chart, Donut, Sparkline } from "@p_lib/web";

<Chart kind="bar" series={[{ name: "Ping", values: pings, tone: "info" }]} labels={names} height={11} />
<Donut slices={[{ label: "Apples", value: 3 }, { label: "Gems", value: 2 }]} />
<Sparkline values={fps} tone="success" />
```

Les graphiques sont en SVG, suivent la taille de la page et utilisent les couleurs du thème.

## Palette de commandes

`p_lib palette` ouvre une recherche sur toutes les commandes que le joueur peut lancer sans argument, plus les entrées enregistrées par les addons. Les joueurs y lient une touche (`bind f6 "p_lib palette"`) ou règlent la préférence `p_lib_palette_key`.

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

La recherche est floue (lettres dans l'ordre, les débuts de mots comptent plus, accents ignorés).

Dans une application web :

```jsx
import { CommandPalette, useHotkey } from "@p_lib/web";

const [open, setOpen] = useState(false);
useHotkey("ctrl+k", () => setOpen((v) => !v));

<CommandPalette open={open} items={[{ id: "go:shop", label: "Go to the shop", icon: "money", run: () => setTab("shop") }]}
    onRun={(item) => item.run()} onClose={() => setOpen(false)} placeholder={t("p_lib.ui.palette_placeholder")} />
```
