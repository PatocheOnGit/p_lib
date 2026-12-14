---
url: https://patocheongit.github.io/p_lib/api/web.md
description: >-
  p_lib web UI API: Lua views and handlers, and the @p_lib/web Preact runtime
  with store, bridge, translations and components for GMod Chromium.
---

# Web UI

Loaded with `uses = { "web" }`. Guide: [Web UI](/guide/web-ui).

## Lua (client)

| Function | |
|---|---|
| `Web.RegisterApp(id, { bundle, namespaces })` | declare an app ; `bundle` defaults to `id`, `namespaces` lists the phrase namespaces sent to the page |
| `Web.Open(id, opts)` → view | `parent`, `dock`, `w h x y`, `state`, `handlers`, `namespaces`, `onReady(view)`, `onClose(view)`, `fallback(parent, view)`, `burst`, `rate` |
| `Web.Window(id, opts)` → view, frame | same in a `PLib.Frame` ; `title`, `icon`, `size`, `rememberKey` |
| `Web.Supported()` → `ok, reason` | `disabled`, `player`, `awesomium`, `missing`, `runtime` |
| `Web.RegisterPortal(kind, { check(item), create(parent), apply(panel, props, w, h) })` | new native portal type |
| `Web.Prewarm()` | fill the page pool (`p_lib.webPool`) |
| `Web.RefreshTokens()`, `Web.RefreshPhrases()` | done for you on theme, scale and language changes |
| `Web.AddChunk(id, index, count, hash, text)`, `Web.Bundle(id)`, `Web.HasBundle(id)` | generated bundle files |
| `Web.MAX_PAGE` | 1400 KB |

### View

| Method | |
|---|---|
| `view:Handle(type, schema, fn(view, data))` | accept a message type ; return a value or a promise to answer `request()` |
| `view:Set(path, value)`, `view:Patch({ [path] = value })` | update the page store (batched per frame) |
| `view:Emit(event, data)` | event for `useEvent` / `on` |
| `view:SetPaused(paused)` | pause CSS animations |
| `view:IsReady()`, `view:Close()` | |
| `view.panel`, `view.frame`, `view.fallback`, `view.reason`, `view.rejected` | |

Messages from the page: JSON, 64 KB max, rate limited (`burst` 240, `rate` 120 per second by default), decoded with depth and size limits, type declared, schema checked. Rejections fire the hook `PLib.Web.OnRejected(view, reason)`.

## JavaScript (`@p_lib/web`)

### Bridge and state

| API | |
|---|---|
| `mount(Component, props)` | render once Lua connected the page |
| `request(type, data, timeout = 10000)` → promise | answered by a Lua handler ; rejects with the error key |
| `send(type, data)` | fire and forget |
| `on(event, fn)` → unsubscribe, `useEvent(event, fn)` | events from `view:Emit` |
| `useRequest(type)` → `[run(data), { loading, error, data }]` | |
| `store.get(path, fallback)`, `store.set`, `store.update(path, fn)`, `store.peek`, `store.signal(path)`, `useStore(path, fallback)` | reactive values (Preact signals) |
| `env` | `app`, `view`, `lang`, `motion`, `paused`, `dev` |
| `t(fullKey, args)`, `useT(namespace)`, `i18n.has(key)`, `i18n.language()`, `formatNumber(n, options)` | |
| `report(error)` | send an error to the Lua console |

### Components

| Component | Props |
|---|---|
| `Button` | `variant` (`primary secondary ghost danger success`), `size` (`sm lg`), `icon`, `loading`, `disabled`, `onClick`, `title` |
| `Stack` | `dir` (`col row`), `gap`, `align`, `justify`, `wrap`, `grow`, `pad` |
| `Grid` | `min` (column width in rem), `gap` |
| `Card` | `title`, `icon`, `actions`, `padded` |
| `Text` | `tone` (`muted primary success warning danger info`), `size` (`xs sm md lg xl`), `weight` |
| `Heading` | `level` |
| `Badge` | `tone` |
| `Icon` | `name`, `size` |
| `Empty`, `Spinner`, `Progress` (`value max indeterminate tone`), `Tooltip` (`text`) | |
| `Field`, `TextField` | `label hint error value onInput onEnter placeholder type maxLength icon multiline` |
| `Toggle`, `Checkbox` | `checked onChange label disabled` |
| `Slider` | `label value min max step onChange onCommit format` |
| `Select` | `label options = [{ value, label, icon }] value onChange placeholder` |
| `Tabs` | `tabs = [{ id, label, icon, badge }] value onChange` |
| `Modal` | `open title onClose actions width` (Escape and outside click close it) |
| `VirtualList` | `items rowHeight render(item, i) rowKey empty` |
| `Table` | `columns = [{ key, label, width, align, sortable, render, value }] rows rowKey onRowClick selected empty initialSort` |
| `Avatar`, `Model`, `SpawnIcon` | native portals: `steamid size round` / `model spin fov width height` / `model skin size` |
| `Chart` | `kind` (`line area bar`), `series = [{ name, values, tone }]`, `labels`, `height`, `min`, `max`, `format` |
| `Donut` | `slices = [{ label, value, tone }]`, `size`, `format` |
| `Sparkline` | `values`, `tone`, `height` |
| `CommandPalette` | `open items = [{ id, label, hint, icon, keywords }] onRun onClose placeholder` |

Helpers: `cx(...)` (class names), `useDebounced(value, ms)`, `useHotkey("ctrl+k", fn)`, `fuzzy(query, text)`, `fuzzySearch(query, items, text, limit)`, `niceScale(lo, hi, ticks)`.

The runtime also exposes `preact`, `preact/hooks` and `@preact/signals` to apps: import them normally, the build maps them to the shared copy.

### CSS variables

`--pl-bg --pl-surface --pl-surface-hover --pl-surface-active --pl-header --pl-primary --pl-primary-hover --pl-success --pl-warning --pl-danger --pl-info --pl-text --pl-text-muted --pl-text-on-accent --pl-border --pl-focus --pl-overlay --pl-shadow --pl-radius --pl-font-xs ... --pl-font-xxl --pl-scale`, generated from the player's native theme. `1rem` follows the UI scale.

## Build

`node web/build.mjs` builds the runtime and the registered apps ; `--only <name>`, `--check` (fails if bundles are stale), `--watch --serve <port>` (dev server), `--app <entry> --id <id> --out <lua folder> --name <prefix>` for any app.
