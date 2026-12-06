---
description: "API de l'interface web de p_lib : vues et gestionnaires Lua, et runtime Preact @p_lib/web avec store, pont, traductions et composants pour le Chromium de GMod."
---

# Interface web

Chargée avec `uses = { "web" }`. Guide : [Interface web](/fr/guide/web-ui).

## Lua (client)

| Fonction | |
|---|---|
| `Web.RegisterApp(id, { bundle, namespaces })` | déclare une application ; `bundle` vaut `id` par défaut, `namespaces` liste les espaces de noms de phrases envoyés à la page |
| `Web.Open(id, opts)` → vue | `parent`, `dock`, `w h x y`, `state`, `handlers`, `namespaces`, `onReady(view)`, `onClose(view)`, `fallback(parent, view)`, `burst`, `rate` |
| `Web.Window(id, opts)` → vue, fenêtre | pareil dans une `PLib.Frame` ; `title`, `icon`, `size`, `rememberKey` |
| `Web.Supported()` → `ok, reason` | `disabled`, `player`, `awesomium`, `missing`, `runtime` |
| `Web.RegisterPortal(kind, { check(item), create(parent), apply(panel, props, w, h) })` | nouveau type de portail natif |
| `Web.Prewarm()` | remplit le pool de pages (`p_lib.webPool`) |
| `Web.RefreshTokens()`, `Web.RefreshPhrases()` | fait pour vous aux changements de thème, d'échelle et de langue |
| `Web.AddChunk(id, index, count, hash, text)`, `Web.Bundle(id)`, `Web.HasBundle(id)` | fichiers de bundle générés |
| `Web.MAX_PAGE` | 1400 Ko |

### Vue

| Méthode | |
|---|---|
| `view:Handle(type, schema, fn(view, data))` | accepte un type de message ; renvoyer une valeur ou une promesse répond à `request()` |
| `view:Set(path, value)`, `view:Patch({ [path] = value })` | met à jour le store de la page (groupé par image) |
| `view:Emit(event, data)` | événement pour `useEvent` / `on` |
| `view:SetPaused(paused)` | met en pause les animations CSS |
| `view:IsReady()`, `view:Close()` | |
| `view.panel`, `view.frame`, `view.fallback`, `view.reason`, `view.rejected` | |

Messages venant de la page : JSON, 64 Ko maximum, limités en fréquence (`burst` 240, `rate` 120 par seconde par défaut), décodés avec des limites de profondeur et de taille, type déclaré, schéma vérifié. Les rejets déclenchent le hook `PLib.Web.OnRejected(view, reason)`.

## JavaScript (`@p_lib/web`)

### Pont et état

| API | |
|---|---|
| `mount(Component, props)` | affiche une fois que Lua a connecté la page |
| `request(type, data, timeout = 10000)` → promesse | répondue par un gestionnaire Lua ; rejetée avec la clé d'erreur |
| `send(type, data)` | envoi sans réponse |
| `on(event, fn)` → désabonnement, `useEvent(event, fn)` | événements de `view:Emit` |
| `useRequest(type)` → `[run(data), { loading, error, data }]` | |
| `store.get(path, fallback)`, `store.set`, `store.update(path, fn)`, `store.peek`, `store.signal(path)`, `useStore(path, fallback)` | valeurs réactives (signals Preact) |
| `env` | `app`, `view`, `lang`, `motion`, `paused`, `dev` |
| `t(fullKey, args)`, `useT(namespace)`, `i18n.has(key)`, `i18n.language()`, `formatNumber(n, options)` | |
| `report(error)` | envoie une erreur dans la console Lua |

### Composants

| Composant | Props |
|---|---|
| `Button` | `variant` (`primary secondary ghost danger success`), `size` (`sm lg`), `icon`, `loading`, `disabled`, `onClick`, `title` |
| `Stack` | `dir` (`col row`), `gap`, `align`, `justify`, `wrap`, `grow`, `pad` |
| `Grid` | `min` (largeur de colonne en rem), `gap` |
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
| `Modal` | `open title onClose actions width` (Échap et un clic à l'extérieur la ferment) |
| `VirtualList` | `items rowHeight render(item, i) rowKey empty` |
| `Table` | `columns = [{ key, label, width, align, sortable, render, value }] rows rowKey onRowClick selected empty initialSort` |
| `Avatar`, `Model`, `SpawnIcon` | portails natifs : `steamid size round` / `model spin fov width height` / `model skin size` |
| `Chart` | `kind` (`line area bar`), `series = [{ name, values, tone }]`, `labels`, `height`, `min`, `max`, `format` |
| `Donut` | `slices = [{ label, value, tone }]`, `size`, `format` |
| `Sparkline` | `values`, `tone`, `height` |
| `CommandPalette` | `open items = [{ id, label, hint, icon, keywords }] onRun onClose placeholder` |

Aides : `cx(...)` (noms de classes), `useDebounced(value, ms)`, `useHotkey("ctrl+k", fn)`, `fuzzy(query, text)`, `fuzzySearch(query, items, text, limit)`, `niceScale(lo, hi, ticks)`.

Le runtime expose aussi `preact`, `preact/hooks` et `@preact/signals` aux applications : importez-les normalement, le build les relie à la copie partagée.

### Variables CSS

`--pl-bg --pl-surface --pl-surface-hover --pl-surface-active --pl-header --pl-primary --pl-primary-hover --pl-success --pl-warning --pl-danger --pl-info --pl-text --pl-text-muted --pl-text-on-accent --pl-border --pl-focus --pl-overlay --pl-shadow --pl-radius --pl-font-xs ... --pl-font-xxl --pl-scale`, générées depuis le thème natif du joueur. `1rem` suit l'échelle de l'interface.

## Build

`node web/build.mjs` construit le runtime et les applications enregistrées ; `--only <name>`, `--check` (échoue si des bundles sont périmés), `--watch --serve <port>` (serveur de dev), `--app <entry> --id <id> --out <dossier lua> --name <préfixe>` pour n'importe quelle application.
