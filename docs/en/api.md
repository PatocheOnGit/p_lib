# p_lib API reference (1.2.3)

Everything lives under the `PLib` global. Addons should go through their context (`PLib.Get(id)`, see the [guide](guide.md)), which prefixes names, settings, network messages and tables for them.

## Kernel

| API | What it does |
|---|---|
| `PLib.Util` | `IsUtf8`, `Utf8Length`, `Utf8Truncate`, `Trim`, `Sanitize(s, max)` (control, bidi, zero-width and BOM characters removed), `Format("{x}", args)`, `IsList`, `Copy`, `Equal`, `SortedKeys`, `Count`, `GlobToPattern`, `MatchAny`, `EscapePattern`, `Identity`, `Date`, `IsSteamID64`, `ToSteamID64`, `SplitArgs`, `Protect`, `RunHook`, `Platform`, `BinaryModule(name)` |
| `PLib.Logger(name)` / `PLib.Log` | `Debug/Info/Warn/Error` (convars `p_lib_debug`, `p_lib_debug_cl`) |
| `PLib.Version` | `Parse`, `Compare`, `Satisfies(version, "^1.2")` |
| `PLib.Events.New()` | `:On(event, owner, fn)`, `:Off`, `:Emit` (the owner is an id or a panel, cleaned up once invalid; errors are isolated) ; global `PLib.On/Off/Emit` |
| `PLib.RateLimit.New(burst, perSecond)` | `:Take(key, cost)`, `:Reset(key)` |
| `PLib.Loader` | `File Expand Lang Run Send`, `timings` (phases and per-file times, see `p_lib boot`) |
| `PLib.Build` | `"dev"` for a development copy, the build id of a release otherwise |

## Toolkit (shared, pure, tested offline)

| API | Content |
|---|---|
| `PLib.Math` | `Clamp Lerp InverseLerp Remap Smoothstep Smootherstep Approach ExpDecay SmoothDamp Spring Round RoundTo Wrap PingPong WrapAngle AngleDelta LerpAngle Sign IsFinite Sum Mean Median Percentile StdDev Tween CubicBezier NiceScale`, `Math.Ease.*` (30 curves, `ease/easeIn/easeOut/easeInOut` match CSS) |
| `PLib.Vec` | in-place operations: `Set Add Sub Scale MulAdd Lerp Cross Normalize ClosestPointOnSegment CatmullRom QuadraticBezier CubicBezier LerpAngle Predict LeadTarget` ; `Dot LengthSqr Length DistSqr Dist2DSqr DistanceToSegment LaunchAngles` ; `Vec.Path(points)` → `:Length()`, `:At(distance, out)` at constant speed |
| `PLib.Geom` | rectangles (`RectContains Intersects Intersection Union Fit Cover Center`), polygons (`PointInPolygon PolygonArea PolygonCentroid ConvexHull`), segments, `PointInAABB AABBOverlap RayPlane RaySphere RayAABB` |
| `PLib.Color` | `Hex ToHex ToHSV FromHSV ToHSL FromHSL ToOKLab FromOKLab ToOKLCH FromOKLCH Mix Lerp WithAlpha Lighten Darken Luminance Contrast ReadableOn Equal Palette(accent, "dark"/"light")` |
| `PLib.Format` | `Number(n, decimals, lang)`, `Compact`, `Percent`, `Bytes`, `Money` (through the `economy` capability), `RegisterLocale` |
| `PLib.Time` | `ParseDuration("1h30m", defaultUnit)` (`perm` → `Time.PERMANENT`), `FormatDuration(s, {parts, short, lang})`, `Clock`, `Relative` |
| `PLib.DS` | `LRU Ring Heap Deque Set Pool` |
| `PLib.Async` | promises (`Promise Resolve Reject All Race Delay Timeout Wrap Retry`), `Run(fn)` + `Await(p)`, `Debounce`, `Throttle` |
| `PLib.Serialize` | `ToJS` (JSON safe to embed in JavaScript), `DecodeJSON(text, limits)`, `EncodeJSON`, `Base64Encode/Decode`, `CRC32`, `Hex`, `SHA256`, `Object(t)` |
| `PLib.Text` | `Codes ToCodes FromCodes Encode Length Sub Lower Upper Fold Fuzzy FuzzySearch Levenshtein Closest EscapeHTML EscapePattern EscapeLike Slug Truncate Split StartsWith EndsWith` |
| `PLib.Random` | `New(seed)` (xoshiro128**, same results on every realm) → `Next NextUInt Int Float Bool Pick Shuffle Gaussian Weighted State SetState` ; `Hash`, `LootTable(entries, {rolls, unique, guaranteed}):Roll(rng)` |
| `PLib.Progression` | `Curve({type = linear/exponential/power/table, ...})` → `XpFor LevelFor Progress` ; `RoundNice` |

## Services

| API | What it does |
|---|---|
| `PLib.Schema` | `Check(def, value)` → `ok, normalized` ; types `bool int number string enum list map struct color steamid vector` ; `Register`, `Validate` |
| `PLib.I18n` | `Add(code, phrases, namespace)`, `T(ns, key, args, lang)`, `PluralCategory(lang, n)`, `Languages`, `GetLanguage` ; plurals `{ one = ..., other = ... }` (en, fr, de, es, it, pt, ru, uk, pl, cs, ja, zh...) |
| `PLib.Config` | `Define Get IsDefault Default Override OnChanged Keys Namespaces` ; server: `Set Reset Load CanEdit` ; client: `RequestAll Set Reset CanEdit` |
| `PLib.Prefs` | validated client preferences: `Define Get Set OnChanged` |
| `PLib.Perm` | `Register Has CanTarget UsesCAMI Fallback` ; server: `GrantedFor PlayersWith Invalidate` ; `p_lib.permissionOverrides` when CAMI is absent |
| `PLib.Net` | `Register Receive Send SendToServer RegisterCodec AbuseCount` ; `RegisterRequest Answer Request RequestAsync` ; codecs include `player` (refusals travel in `<name>.fail`) ; `RegisterStream Stream StreamToServer ReceiveStream` |
| `PLib.Sync` | server: `IsReady WhenReady ReadyPlayers` ; hook `PLib.PlayerReady` |
| `PLib.Notify` | server `(recipients, ns, key, args, kind)` ; client `(ns, key, args, kind)`, hook `PLib.Notify.Show` to replace the display |
| `PLib.Storage` | `Define Insert Upsert Select First Count Update Delete Batch OnReady` ; drivers `sqlite` (default), `mysql` (MySQLOO), `memory` ; settings in `data/p_lib/database.json` ; missing columns are added |
| `PLib.Commands` | `Root Add ChatAlias Run Parse FindPlayer ParseChat` ; arguments `player steamid int number string rest duration bool enum` |
| `PLib.Scheduler` | `Run(id, fn(job), {budget, onDone, onError})` (`job:Check()` yields once the budget in ms is spent), `Cancel`, `IsRunning`, `Batch` |
| `PLib.Capabilities` | `Provide(name, id, {priority, detect, Handles, ...})`, `Get`, `For(name, subject, method)`, `Has`, `List`, `Refresh` ; `PLib.Capability` = `For` |
| `PLib.Content` | `AddWorkshop`, `DetectWorkshopId`, `Mount` |
| `PLib.Addons` | `Get`, `Status`, `Extend(fn(A, manifest))`, `Problem(id, text)`, `problems` |

## `world` module (`uses = { "world" }`)

| API | What it does |
|---|---|
| `PLib.Trace` | `Line Hull Eye LineOfSight Ground Ceiling IsFree FindFreeSpot(origin, {radius, step, mins, maxs, filter, maxDrop, lineOfSight}) NavPoint` ; results of `Line`/`Hull` are reused tables: copy them to keep them |
| `PLib.Spatial` | `Grid(cellSize)` → `:Insert Update Remove Query(x, y, z, r) Count` ; `PlayersInRadius PlayersInCone Nearest InBox Recipients` ; server `PVS(pos)` |
| `PLib.Zones` | `Define(id, {type = box/sphere/prism, ...}, {track, data})`, `Remove Get Contains At Inside IsInside PlayersIn On("enter"/"leave", owner, fn) Check` ; staggered checks (`p_lib.zoneInterval`), free without zones |
| `PLib.Entities` | `Set Get Owner Count` ; server `Spawn(class, {pos, ang, model, owner, tag, limit, lifetime, freeze, undo})`, `Lifetime`, `RemoveTagged` ; server-side metadata, never NWVars |
| `PLib.State` | per-player state **with a visibility rule**: `Define("ns.key", {type..., visibility = self/all/privilege/nearby/none, privilege, radius})`, `Get` ; server `Set CanSee Recipients SendSnapshot ScanNearby` ; batched every 50 ms, snapshot on handshake and privilege change ; `nearby` values reach players within `radius` and are erased when they leave it ; hook `PLib.State.OnChanged` |
| `PLib.Players` | `Find` ; server `Cooldown ResetCooldown SessionTime IsAFK Touch` ; state `p_lib.afk` (`p_lib.afkSeconds`), hook `PLib.Players.OnAFK` |
| `PLib.Input` | `Action("ns.id", {default = KEY_X})` (rebindable key, read by the server through userinfo), `KeyFor IsDown On("press"/"release")` ; client `SetKey Conflict KeyName HoldProgress` ; server `StartHold(ply, {action, duration, target, maxDistance, cancelOnMove, cancelOnDamage, onComplete, onCancel, ns, label})`, `CancelHold` ; hook `PLib.Input.DrawHold` |
| `PLib.Clock` | `ParseHHMM NextDaily Remaining ServerTime` ; server `StartCountdown StopCountdown Daily CancelDaily` ; client `Sync` |
| `PLib.Chat` | `Parse(template, args)` (`[c=primary]...[/c]` or `[c=#RRGGBB]` markers, arguments cannot inject colors) ; server `Send Broadcast` ; client `Show`, hook `PLib.Chat.Show` |
| `PLib.Audio` | `IsValidPath IsAllowedURL` ; server `PlayFor` ; client `Play Play3D Loop StopLoop Stream` (allowed domains in `p_lib.audioDomains`) ; volume per category `p_lib_volume_ui/effects/music` |
| `PLib.Diag` | `NetReport`, `ProfileHooks(seconds, cb)` ; commands `p_lib profile [s]`, `p_lib netstats` ; client errors reported when `p_lib.clientDiagnostics` |
| `PLib.World3D` | `EdgePoint FadeAlpha` ; client `Label/RemoveLabel` (camera-facing 3D2D, fading, occlusion), `Marker/RemoveMarker` (markers, off-screen arrows) |
| `PLib.Camera` | `FindShot OrbitPoints` ; client `Play({points, duration, target, ease, fov})`, `Orbit`, `Stop`, `IsPlaying`, `Shake` |
| `PLib.Effects` | client: `Material Additive Burst Flash Vignette` |

## `ui` module (`uses = { "ui" }`)

| API | What it does |
|---|---|
| `PLib.UI` | `S(px)`, `ComputeScale`, `Breakpoint`, `BlurEnabled`, `MotionEnabled`, `Approach`, `ScaledTall/ScaledWide`, `On/Off/Emit` (`ScaleChanged`, `ThemeChanged`, `ScreenChanged`), `LerpColor`, `WithAlpha`, `Frame(title, spec)`, `TopFrame`, `Label`, `Menu(items, x, y)`, `Modal`, `Confirm`, `Prompt`, `SetTooltip`, `HideTooltip` |
| `UI.Theme` | `Register(id, {base, accent, mode, colors, fonts, fontSizes, radius})`, `Get`, `Color(token)`, `List`, `Rebuild`, `Validate`, `COLORS` (24 tokens) |
| `UI.Fonts` | `Get(size or px, weight)`, cached and rebuilt when the scale, theme or language changes |
| `UI.Icons` | `Get(name, px)`, `Register(name, path with {size}, glyph, fallback)`, `IsGlyph`, `Has`, `List` (58 icons, silkicon fallback) |
| `UI.Draw` | `Box BoxEx Outline Circle Shadow Text TextSize Icon IconRotated Blur Ellipsis Wrap UsesShaders` (RNDX when available) |
| `UI.Shapes` | allocation-free shapes: `RectPath Fill Stroke FillSegment StrokeSegment Arc Ring Circle Polygon Line Quad` (corners `round`, `cut`, `notch`, `slant`, `pixel`) |
| `UI.Anim` | `To(target, field, value, duration, easing, done)`, `Stop`, `IsRunning` (one `Think` hook, none while idle) |
| `UI.Layout` | `GridColumns GridCell VisibleRange ClampScroll FrameSize Fit ScrollbarGrip Distribute ColumnWidths` |
| Components `vgui.Create("PLib.X")` | `Frame Button IconButton Label Toggle Checkbox Slider TextEntry Dropdown Tabs ScrollPanel VirtualList Table Pager Menu Tooltip Progress Spinner Badge Grid Stack Card Sidebar Avatar Chart` |
| `PLib.Chart` | `SetKind("line"/"area"/"bar"/"donut")`, `SetSeries({{name, values, color}})`, `SetLabels`, `SetFormat`, `SetRange` ; hover tooltip |
| `UI.Toasts` | `Push(text, kind, {seconds, sound})`, `Clear` ; replaces the `PLib.Notify` display when `p_lib.toasts` |
| `UI.Hub` | `Open(page)`, `Pages`, `Specs`, `Editor(parent, def, value, commit, valueLabel)`, `CategoryLabel(ns, category)` ; `p_lib menu`, chat `!plib` |
| `UI.Palette` | `Register(id, {label, hint, icon, keywords, run, visible})`, `Entries`, `Search(query, entries, limit)`, `Open` ; lists every command the player may run without arguments ; `p_lib palette`, key preference `p_lib_palette_key` |
| `UI.Derma` | restyles `Derma_Message`, `Derma_Query`, `Derma_StringRequest` (`p_lib.restyleDerma`, `p_lib_ui_derma`) |

## `web` module (`uses = { "web" }`)

Lua (client):

| API | What it does |
|---|---|
| `Web.RegisterApp(id, {bundle, namespaces})` | declares an app ; `bundle` = generated bundle id (defaults to `id`), `namespaces` = phrases sent to the page |
| `Web.Open(id, opts)` → view | `opts`: `parent`, `dock`, `w h x y`, `state` (initial values, `Serialize.Object`), `handlers = { type = { schema, fn } }`, `namespaces`, `onReady(view)`, `onClose(view)`, `fallback(parent, view)`, `burst`, `rate` |
| `Web.Window(id, opts)` → view, frame | the same inside a `PLib.Frame` (`title`, `icon`, `size`, `rememberKey`) ; closing the frame closes the view |
| `view:Handle(type, schema, fn(view, data))` | accepted JS message ; the return value (or a `PLib.Async` promise) answers `request()` |
| `view:Set(path, value)`, `view:Patch(t)`, `view:Emit(event, data)` | state and events to the page, one batch per frame |
| `view:Close()`, `view:IsReady()`, `view.fallback`, `view.reason`, `view.rejected` | |
| `Web.Supported()` → ok, reason | `disabled`, `player`, `awesomium`, `missing`, `runtime` ; `size` when a page exceeds `Web.MAX_PAGE` (1400 KB, Chromium URL limit) |
| `Web.RegisterPortal(type, {check, create, apply})` | new native portal type (built in: `avatar`, `model`, `spawnicon`) |
| `Web.AddChunk`, `Web.Bundle`, `Web.HasBundle` | bundles generated by `web/build.mjs` |

JS (`import { ... } from "@p_lib/web"`):

| API | What it does |
|---|---|
| `mount(Component)` | renders the app once Lua has connected the page |
| `send(type, data)`, `request(type, data, timeout)` → promise, `on(event, fn)`, `useEvent`, `useRequest(type)` → `[run, {loading, error, data}]` | bridge |
| `store.get/set/update/signal/peek`, `useStore(path, fallback)` | state received from Lua (signals) |
| `t(full key, args)`, `useT(namespace)`, `formatNumber`, `i18n.language()`, `i18n.has(key)` | phrases and formats |
| `env` | `app`, `view`, `lang`, `motion`, `dev` |
| components | `Button Card Stack Grid Text Heading Badge Empty Progress Spinner Tooltip Icon Field TextField Toggle Checkbox Slider Select Tabs Modal VirtualList Table Avatar Model SpawnIcon Chart Donut Sparkline CommandPalette`, `cx`, `useDebounced`, `useHotkey("ctrl+k", fn)`, `fuzzy`, `fuzzySearch`, `niceScale` |
| `devHandlers`, `devConnect` | dev mode outside the game (`dev.js`) |

Build: `node web/build.mjs` (everything), `--only <name>`, `--check`, `--watch --serve 5173`, `--app <entry> --id <id> --out <lua folder> --name <prefix>`.

## Packs (loaded when an addon lists them in `uses`)

| Pack | API |
|---|---|
| `integrations` | `PLib.Capability(name, subject, method)` ; `Integrations.Add(id, {priority, detect, provides})`, `Enabled`, `IsActive`, `Status`, `Call` ; capabilities `economy` (`Get Format CanAfford Add`), `job` (`Name IsPolice IsMedic Set`), `police`, `owner` (`Get`), `vehicle` (`Name Health Fuel SetFuel Repair Passengers`), `admin` (`Name`), `spectate` (`Start`), `gamemode` (`Name IsRoleplay`) ; adapters for DarkRP, Helix, NutScript, TTT, CPPI, simfphys, LVS, SVMod, VCMod, ULX, SAM, sAdmin, xAdmin, FAdmin ; `p_lib integrations` |
| `http` | server: `Http.Request({url, method, headers, body, contentType})`, `Get`, `PostJSON`, `Discord(webhook, message)`, `JSON(response)` → promises ; `A.Http.*` (rate limit per addon) ; `Http.ParseURL`, `HostMatches`, `Allowed`, `ImageKind` ; `Http.Backend()` (gmsv_reqwest, gmsv_chttp or HTTP, `p_lib.httpBackend`) ; client: `PLib.Images.Get(url, {hosts})` → `{material, path, asset}`, `Images.Clear` ; `A.Images.Hosts(list)`, `A.Images.Get(url)` (addon image hosts, `p_lib.addonImageHosts`, `p_lib hosts`) |
| `data` | server: `A.Data.Get(key, default) Set Delete Update(key, fn, default) Increment All`, `A.Data.Player(ply or SteamID64)`, `A.Data.File(name)` ; `PLib.Data.*(ns, target, key...)`, `ExportConfig(ns)`, `ImportConfig(ns, actor)` ; shared: `PLib.Files.WriteJSON(path, table, pretty)`, `ReadJSON(path, default)` → value, source (`main`, `backup`, `missing`), `Delete`, `Valid` ; `p_lib config_export|config_import <namespace>` |
| `items` | `A.Items.Register(name, {name, icon, model, stack, weight, data, Use, usable, noDestroy})`, `A.Items.Id(name)`, `Items.Name(id, args)`, `Items.Inventory({slots, maxWeight})` → `Add Remove RemoveAt Move Room Count Has Weight FreeSlots List Serialize Load` ; server: `Items.Open(key, opts)`, `ForPlayer(ply)`, `Of(ply)`, `Save`, `Close`, `Watch`, `EnablePlayerInventories()`, hooks `PLib.Items.Changed`, `PLib.Items.CanUse`, `PLib.Items.CanDestroy` ; client: `Items.Mine()`, `Items.Action(action, slot, to, count)`, `Items.Describe(inv)`, hook `PLib.Items.Synced` |
| `bases` | `Bases.Weapon(class, def)`, `Bases.Entity(class, def)` ; weapon: `PLibName`, `PLibVars`, `PLibPrimary/PLibSecondary`, `PLibCooldown`, `PLibRange`, `self:PLibAction(s)`, `PLibTrace(range)`, `PLibFirstTime(fn)`, `PLibNotify(ns, key, args)` ; entity: `PLibModel`, `PLibVars`, `PLibUse(ply)`, `PLibUseDistance`, `PLibUseCooldown`, `PLibDrawInfo`, `PLibScreen` (table or function), `PLibInit`, `PLibRemove`, `self:PLibOwner()` |
| `screens` | client: `Screens.Attach(ent, {app, w, h, scale, pos, ang, reach, handlers, state, namespaces, onReady})`, `Detach(ent)`, `Count()` ; runtime: `__plib.pointer(x, y, "move"/"click"/"leave")`, class `pl-hover` |

## `dev` module (`uses = { "dev" }`)

| API | What it does |
|---|---|
| `PLib.Test` | `Suite(ns, name, {realm, timeout}, fn(t))` ; `t:Check Equal Near Throws Await Wait Log` ; `RunServer`, `RunClient` ; `p_lib test <filter> [server/client/all]` |
| `PLib.Bench` | `Measure(fn, iterations)`, `Report(name, data)` (also printed in the server console) |

## p_lib settings and commands

Settings (`p_lib config <key> <JSON>` or the hub): `p_lib.language`, `useGameLanguage`, `chatCommands`, `chatPrefixes`, `contentDelivery`, `workshopId`, `permissionOverrides`, `streamChunksPerSecond`, `ui*`, `toast*`, `restyleDerma`, `web*`, `zoneInterval`, `afkSeconds`, `audioDomains`, `clientDiagnostics`, `integrationsDisabled`, `http*`, `image*`, `items*`, `screens*`.

Commands: `p_lib status | version | boot [n] | config [key] [JSON] | config_reset <key> | config_export <ns> | config_import <ns> | languages | menu | palette | integrations | profile [s] | netstats | test`.
