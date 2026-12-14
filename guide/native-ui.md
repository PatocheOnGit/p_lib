---
url: https://patocheongit.github.io/p_lib/guide/native-ui.md
description: >-
  Native Derma UI kit for Garry's Mod: generated themes, screen scaling, fonts,
  icons, rounded shapes with RNDX, 24 components, toasts and a settings hub.
---

# Native UI

Add `"ui"` to `uses`. Everything here is client side.

## Scale, theme, fonts

* `PLib.UI.S(px)` scales a size designed for 1080p to the player's screen (0.75 to 2, times their `p_lib_ui_scale` preference). Write every size through `S()`.
* `PLib.UI.Theme.Color("primary")` gives a color of the active theme. 24 tokens: `bg surface surfaceHover surfaceActive header primary success warning danger info text textMuted textOnAccent border focus overlay shadow`... Themes `dark`, `light` and `contrast` are generated from one accent color (`p_lib.uiAccent`); players can pick theirs if `p_lib.uiThemeChoice` is on.
* `PLib.UI.Fonts.Get("md", "semibold")` returns a font name built for the current scale (sizes `xs sm md lg xl xxl` or a number of pixels, weights `regular medium semibold bold`). Fonts are rebuilt when the scale, theme or language changes.

```lua
local UI = PLib.UI
local S, Draw, Theme, Fonts = UI.S, UI.Draw, UI.Theme, UI.Fonts

function PANEL:Paint(w, h)
    Draw.Box(0, 0, w, h, Theme.Color("surface"), S(6))
    Draw.Icon("star", S(10), S(10), S(20))
    Draw.Text("Hello", Fonts.Get("lg", "semibold"), S(40), h / 2, Theme.Color("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end
```

`Draw` uses RNDX shaders for smooth rounded boxes, shadows and blur when available, and falls back to polygons.

## Components

Create them with `vgui.Create("PLib.<Name>")`:

| Component | Notes |
|---|---|
| `Frame` | `UI.Frame(title, { w, h, minW, minH, maxW, maxH })`, `:GetBody()`, `:Open()`, `:Close()`, `:SetIcon`, `:SetRememberKey` (keeps size and position), header actions |
| `Button`, `IconButton` | `:SetLabel`, `:SetIcon`, `:SetVariant("primary"/"success"/"warning"/"danger"/"subtle"/"ghost")`, `:SetLoading` |
| `Label` | `UI.Label(parent, text, size, weight)`, `:SetWrap` |
| `TextEntry` | `:SetPlaceholder`, `:SetMaxLength` (UTF-8 aware), `:SetCounter`, `:SetValidator(fn)`, `OnValueChanged` |
| `Toggle`, `Checkbox`, `Slider` | `:SetValue`, `:GetValue`, `OnChange` ; slider `:SetRange(min, max, step)` |
| `Dropdown` | `:SetOptions({ { value = ..., label = ..., icon = ... } })`, `:SetValue`, `OnSelect(value)` |
| `Tabs` | `:AddTab(id, label, icon, builder)`, `:SetActive(id)`, `:GetActive()` |
| `Sidebar` | `:SetItems(items)`, `:SetActive(id)` |
| `ScrollPanel` | smooth scrolling, themed bar |
| `VirtualList`, `Table` | thousands of rows, only visible rows painted ; table columns, sorting, `Pager` |
| `Grid`, `Stack`, `Card` | layout: responsive grid (`SetMinCellWidth`), stacks, titled cards |
| `Progress`, `Spinner`, `Badge`, `Avatar` | feedback |
| `Chart` | line, area, bar and donut charts ([Charts](./charts-palette)) |

Dialogs and menus: `UI.Confirm(title, message, label, onConfirm, danger)`, `UI.Prompt(title, message, default, onSubmit, opts)`, `UI.Menu(items, x, y)`, `UI.SetTooltip(panel, text)`.

```lua
local frame = UI.Frame("Shop", { w = 0.5, h = 0.6, minW = 520, minH = 360 })
frame:SetIcon("money")
local tabs = vgui.Create("PLib.Tabs", frame:GetBody())
tabs:Dock(FILL)
tabs:AddTab("buy", "Buy", "plus", function(page) buildBuyPage(page) end)
tabs:AddTab("sell", "Sell", "minus", function(page) buildSellPage(page) end)
frame:Open()
```

## Toasts and notifications

When `p_lib.toasts` is on, `A.Notify` and `PLib.Notify` show themed toasts instead of the GMod notices. `PLib.UI.Toasts.Push(text, kind, { seconds, sound })` shows one directly. Replace the display entirely with the `PLib.Notify.Show` hook.

## Settings hub

`p_lib menu` (or `!plib`) opens a hub generated from your settings and preferences: the right editor for each type, search, reset to default, translated labels. You do not write any settings UI.

## Animations

`UI.Anim.To(panel, "fraction", 1, 0.2, "outCubic")` animates a field with one shared `Think` hook that stops when nothing moves. `UI.MotionEnabled()` respects the player's "reduce animations" preference.

## Gallery

`p_lib_lab gallery` shows every component, state, icon, shape, chart and theme. It is the quickest way to see what exists.
