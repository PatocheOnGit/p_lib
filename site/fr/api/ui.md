---
description: "API de l'interface native de p_lib pour le Derma de Garry's Mod : échelle, thèmes, polices, icônes, dessin, formes, animations, mise en page, composants, notifications, menu de réglages, palette de commandes."
---

# Interface native

Chargée avec `uses = { "ui" }`, côté client.

## PLib.UI

| Fonction | |
|---|---|
| `S(px)` | taille mise à l'échelle depuis le 1080p |
| `ComputeScale(height, pref)`, `Breakpoint()` (`compact`, `normal`, `wide`) | |
| `ScaledTall(panel, px)`, `ScaledWide(panel, px)` | tailles qui suivent les changements d'échelle |
| `MotionEnabled()`, `BlurEnabled()`, `Approach(current, target, speed)` | |
| `On/Off/Emit(event, ...)` | `ScaleChanged`, `ThemeChanged`, `ScreenChanged` |
| `LerpColor(t, from, to, out)`, `WithAlpha(color, alpha, out)` | |
| `Frame(title, spec)`, `TopFrame()` | |
| `Label(parent, text, size, weight)` | |
| `Menu(items, x, y)` | éléments `{ label, icon, onClick, submenu, separator, disabled, danger, checked }` |
| `Modal(title, build(body, frame), spec)`, `Confirm(title, message, label, onConfirm, danger)`, `Prompt(title, message, default, onSubmit, opts)` | |
| `SetTooltip(panel, text)`, `HideTooltip()` | |

## UI.Theme

`Get()`, `Color(token)`, `List()`, `Register(id, { base, accent, mode = "dark"/"light", colors, fonts, fontSizes, radius })`, `Rebuild()`, `Refresh()`, `Validate(theme)`, `COLORS` (les 24 jetons).

```lua
PLib.UI.Theme.Register("my_addon_red", { base = "dark", accent = Color(220, 60, 60) })
```

## UI.Fonts, UI.Icons

`Fonts.Get(size, weight)` (tailles `xs sm md lg xl xxl` ou pixels ; graisses `regular medium semibold bold`), `Fonts.Rebuild()`.
`Icons.Get(name, px)` → matériau, `Icons.Has(name)`, `Icons.List()`, `Icons.Register(name, "materials/my_addon/icons/{size}/x.png", glyph, fallback)`. Icônes intégrées : `armor arrow_left arrow_right bell block briefcase camera car chat check chevron_* clock close copy document edit eject error external eye freeze fuel heart info lock medkit megaphone menu minimize minus money more mute palette plus question refresh refund search settings shield skull star stats success teleport ticket trash unlock user users warning weapon wrench zone`.

## UI.Draw

`Box(x, y, w, h, color, radius)`, `BoxEx(x, y, w, h, color, radius, tl, tr, bl, br)`, `Outline(x, y, w, h, color, thickness, radius)`, `Circle(cx, cy, radius, color)`, `Shadow(x, y, w, h, radius, spread, intensity, color)`, `Blur(panel, amount, radius)`, `Text(text, font, x, y, color, alignX, alignY)`, `TextSize(text, font)`, `Icon(name, x, y, size, color)`, `IconRotated(name, cx, cy, size, angle, color)`, `Ellipsis(text, font, maxWidth)`, `Wrap(text, font, maxWidth)`, `UsesShaders()`.

## UI.Shapes

Polygones sans allocation : `RectPath(x, y, w, h, corner, r)`, `Fill(x, y, w, h, color, corner, r)`, `Stroke(x, y, w, h, color, t, corner, r)` (coins `round cut notch slant pixel`), `FillSegment(cx, cy, r0, r1, a0, a1, color)`, `StrokeSegment`, `Arc(cx, cy, r, a0, a1, t, color)`, `Ring(cx, cy, r, t, color)`, `Circle(cx, cy, r, color)`, `Polygon(points, color)`, `Line(x1, y1, x2, y2, t, color)`, `Quad(...)`.

## UI.Anim, UI.Layout

`Anim.To(target, field, to, duration, easing, onDone)`, `Anim.Stop(target, field)`, `Anim.IsRunning(target, field)`.
`Layout.GridColumns(width, minCell, gap)`, `GridCell(width, columns, gap)`, `VisibleRange(scroll, viewHeight, rowHeight, count)`, `ClampScroll`, `FrameSize(screenW, screenH, spec, scale)`, `Fit`, `ScrollbarGrip`, `Distribute(total, items, gap)`, `ColumnWidths(columns, total)`.

## Composants

| `vgui.Create(...)` | Méthodes principales |
|---|---|
| `PLib.Frame` | `SetTitle SetIcon SetSizeSpec SetRememberKey SetPadding AddHeaderAction(icon, tooltip, fn, variant) GetBody Open Close` |
| `PLib.Button`, `PLib.IconButton` | `SetLabel SetIcon SetVariant SetLoading SizeToContentsX`, `DoClick` |
| `PLib.Label` | `SetText SetFont(size, weight) SetFontSize SetColorToken SetWrap SetAlign` |
| `PLib.TextEntry` | `SetPlaceholder SetLeadingIcon(name) SetMaxLength SetCounter SetValidator IsValidValue Length`, `OnValueChanged` |
| `PLib.Toggle`, `PLib.Checkbox` | `SetValue(value, silent) GetValue SetLabel`, `OnChange` |
| `PLib.Slider` | `SetRange(min, max, step) SetValue GetValue SetFormat(fn)`, `OnChange` |
| `PLib.Dropdown` | `SetOptions SetValue GetValue`, `OnSelect` |
| `PLib.Tabs` | `AddTab(id, label, icon, builder) SetActive GetActive` |
| `PLib.Sidebar` | `SetItems SetActive GetActive` |
| `PLib.ScrollPanel` | `GetCanvas`, défilement fluide |
| `PLib.VirtualList` | `SetItems SetRowHeight SetRenderer(fn) SetEmptyText SetSelected GetSelected ScrollTo`, `OnRowClick(item, index)` |
| `PLib.Table` | `SetColumns SetRows SetSort(key, direction) SetEmptyText VisibleColumns(width)`, `OnRowClick(row, index)` ; champs des colonnes `key label ratio sortable format colorToken minWidth paint(row, x, y, w, h, hovered, selected)` |
| `PLib.Pager` | `SetPage(page, pages)`, `OnPage` |
| `PLib.Grid` | `SetMinCellWidth SetCellHeight SetGap SetAutoHeight` |
| `PLib.Stack` | `SetDirection SetGap AddItem(panel, size, grow)` |
| `PLib.Card` | `SetTitle SetPadding` |
| `PLib.Progress` | `SetFraction SetKind SetLabel` |
| `PLib.Spinner`, `PLib.Badge` (`SetText SetKind`), `PLib.Avatar` (`SetPlayer SetSteamID`) | |
| `PLib.Chart` | `SetKind SetSeries SetLabels SetFormat SetRange` |

## UI.Toasts, UI.Hub, UI.Palette, UI.Derma

| API | |
|---|---|
| `Toasts.Push(text, kind, { seconds, sound })`, `Toasts.Clear()`, `Toasts.Enabled()` | |
| `Hub.Open(page)`, `Hub.Pages()`, `Hub.Specs(page)`, `Hub.Editor(parent, def, value, commit, valueLabel)`, `Hub.CategoryLabel(ns, category)` | menu de réglages |
| `Palette.Register(id, { label, hint, icon, keywords, visible, run })`, `Palette.Entries()`, `Palette.Search(query, entries, limit)`, `Palette.Open()` | palette de commandes |
| `p_lib.restyleDerma` + préférence `p_lib_ui_derma` | `Derma_Message`, `Derma_Query`, `Derma_StringRequest` restylés |
