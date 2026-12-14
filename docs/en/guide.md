# Building an addon on p_lib

The complete, working model is `p_lib_lab/`: it uses every part of the library and every new feature gets its demo and its tests there. Copy its structure.

## 0. Layout

```
my_addon/
├─ addon.json
├─ lua/p_lib_addons/my_addon.lua      manifest (required)
├─ lua/autorun/my_addon_check.lua     clear message when p_lib is missing (copy the lab's)
├─ lua/my_addon/
│  ├─ lang/en.lua, fr.lua             loaded automatically into the addon namespace
│  ├─ sh_*.lua / sv_*.lua / cl_*.lua  realm from the prefix
│  ├─ web/                            generated web bundles (if the addon has a web UI)
│  └─ tests/                          in-game suites (PLib.Test.Suite)
└─ web/<app>/index.jsx                web UI sources (never shipped as they are)
```

There is no boot file and no loading autorun: **p_lib loads the addon**, after its dependencies, with failures isolated.

## 1. Manifest

```lua
-- lua/p_lib_addons/my_addon.lua
return {
    id = "my_addon",                 -- [a-zA-Z][a-zA-Z0-9_]*, 32 chars max, unique
    name = "My addon",
    version = "1.0.0",               -- semver
    prefix = "mad",                  -- net mad.*, convars mad_*, tables mad_*
    command = "my_addon",            -- console command (defaults to the id)
    requires = { p_lib = "^1.0", other_addon = "^2.0" },
    after = { "vigil?" },            -- soft ordering, ? = optional
    uses = { "ui", "web", "items" }, -- optional p_lib modules and packs
    content = { "self" },            -- send the addon's own Workshop item (its materials, fonts...) ; or Workshop ids
    root = "my_addon/",
    files = { "sh_settings.lua", "sv_logic.lua", "cl_ui.lua", "web/*", "tests/*" },
    dropins = { "my_addon_ext/" },   -- folders other addons may fill
}
```

Version ranges: `^1.2` (same major, at least 1.2; in 0.x same minor), `~1.2.0`, `>=1.2`, `1.2.3`, `*`.

Optional modules: `dev` (tests, benchmarks), `ui` (native interface kit), `web` (HTML interfaces), `world` (traces, zones, player state, input, clock, 3D2D, camera, audio, chat, diagnostics) and the packs `integrations`, `http`, `data`, `items`, `bases`, `screens`. Only what at least one addon lists is loaded and sent to clients.

## 2. The context

```lua
local A = PLib.Get("my_addon")
```

| Field | What it does |
|---|---|
| `A.Log.Info/Warn/Error/Debug` | logs prefixed with `[My addon]` |
| `A.L(key, args, lang)` | translation in the addon namespace, plurals included |
| `A.Notify(...)` | server: `(recipients, key, args, kind)` ; client: `(key, args, kind)` |
| `A.Config.Define/Get/Set/Reset/OnChanged/Override/Keys` | settings `my_addon.<key>`, saved, replicated when `replicated = true`, hidden from logs and players when `secret = true`, edited in the hub |
| `A.Prefs.Define/Get/Set/OnChanged` | player preferences (`mad_<key>` convars), validated by a schema |
| `A.Perm.Register/Has/Name` | privileges `my_addon.<name>` (CAMI when present) ; `my_addon.config` is created for you |
| `A.Net.Register/Receive/Send/SendToServer` | typed, bounded, rate-limited `mad.<name>` messages, guarded by a privilege |
| `A.Net.RegisterRequest/Answer/Request/RequestAsync` | client request → server answer, with a timeout |
| `A.Net.RegisterStream/Stream/StreamToServer/ReceiveStream` | large payloads, split and compressed |
| `A.Storage.Define/Insert/Upsert/Select/First/Count/Update/Delete/Batch` | declared `mad_<name>` tables, never hand-written SQL |
| `A.Commands.Add/ChatAlias` | `my_addon <sub> <typed args>` subcommands and chat commands |
| `A.OnPlayerReady(fn)` | server: the client has loaded its Lua and received settings and privileges |
| `A.Data`, `A.Http`, `A.Items` | added by the `data`, `http` and `items` packs |

## 3. Settings, preferences, translations

```lua
A.Config.Define("price", { category = "shop", type = "int", default = 50, min = 0, max = 100000, replicated = true })
A.Prefs.Define("compact", { type = "bool", default = false, help = "My addon: compact list" })
A.Perm.Register("sell", "admin", "Sell items to other players")
```

Every setting appears in the hub (`p_lib menu`, `!plib`) for players with `my_addon.config`; label it with `config.<key>` in the language files. Language files return plain tables, plurals are `{ one = "...", other = "..." }`:

```lua
-- lua/my_addon/lang/en.lua
return {
    shop = { title = "Shop", bought = { one = "{n} item bought", other = "{n} items bought" } },
    config = { price = "Price of an item" },
}
```

The server only ever sends keys and arguments; each player reads them in their own language.

## 4. Network

```lua
A.Net.Register("buy", {
    dir = "toServer",
    privilege = "use",                       -- becomes my_addon.use
    rate = { 3, 1 },                         -- 3 ahead, then 1 per second
    fields = { { "item", "str", 32 }, { "qty", "u8", { min = 1, max = 10 } } },
})
A.Net.Receive("buy", function(ply, data) ... end)

A.Net.RegisterRequest("balance", { privilege = "use", rate = { 5, 2 }, reply = { { "money", "i32" } } })
A.Net.Answer("balance", function(ply) return true, { money = 42 } end)   -- or return false, "my_addon.error_key"
```

Codecs: `u8 u16 u32 i8 i16 i32 bool float double vec ang ent player color str steamid data list json` (`json` only from server to client). Invalid, oversized, too frequent or unauthorized messages are dropped before your handler and counted (`PLib.Net.AbuseCount`).

## 5. Storage and data

```lua
A.Storage.Define("orders", {
    columns = { { "id", "integer", primary = true, auto = true }, { "steamid", "text", size = 20 }, { "total", "integer", default = 0 } },
    indexes = { { "steamid" } },
})
A.Storage.Insert("orders", { steamid = ply:SteamID64(), total = 120 }, function(id) end)
```

With the `data` pack, small values need no table: `A.Data.Player(ply).Increment("visits")`, `A.Data.Get("jackpot", 0)`, and `PLib.Files.WriteJSON(A.Data.File("state"), t)` writes a JSON file safely.

## 6. Native interface (`ui`)

```lua
local frame = PLib.UI.Frame(A.L("shop.title"), { w = 0.5, h = 0.6, minW = 480, minH = 320 })
local list = vgui.Create("PLib.Table", frame:GetBody())
frame:Open()
```

Themes, fonts, icons and scale are shared by every addon, so all interfaces look and size the same. See the lab gallery (`p_lib_lab gallery`) for every component.

## 7. Web interface (`web`)

Source in `my_addon/web/<app>/index.jsx`, Preact with the p_lib runtime:

```jsx
import { useState } from "preact/hooks";
import { mount, useStore, useT, request, Card, Button, Text } from "@p_lib/web";

const T = useT("my_addon.shop");

function App() {
    const money = useStore("money", 0);
    const [busy, setBusy] = useState(false);
    const buy = () => { setBusy(true); request("buy", { item: "apple" }).finally(() => setBusy(false)); };
    return (
        <Card title={T("title")}>
            <Text>{T("money", { n: money })}</Text>
            <Button icon="money" loading={busy} onClick={buy}>{T("buy")}</Button>
        </Card>
    );
}

mount(App);
```

Build it into Lua files with `node web/build.mjs --app my_addon/web/shop/index.jsx --id my_addon.shop --out my_addon/lua/my_addon/web --name shop`, then on the client:

```lua
PLib.Web.RegisterApp("my_addon.shop", { namespaces = { "my_addon" } })

local view = PLib.Web.Window("my_addon.shop", {
    title = A.L("shop.title"),
    state = PLib.Serialize.Object({ money = 120 }),
    handlers = {
        buy = {
            schema = { type = "struct", fields = { item = { type = "string", maxLength = 32, pattern = "^[%w_]+$" } } },
            fn = function(view, data) return A.Net.RequestAsync("buy", data) end,
        },
    },
    fallback = function(parent, view) ... end,   -- native version when web views are unavailable
})
view:Set("money", 80)
```

Rules: the page asks, the server decides (handlers forward to validated network requests); no full-screen page animated all the time; texts come from the addon phrases. `node web/build.mjs --watch --serve 5173` opens the app in a browser with live reload and fake data from a `dev.js` next to the app; in game, `developer 1` and `p_lib_web_dev http://localhost:5173/` load it from that dev server.

## 8. Packs

- **items**: `A.Items.Register("apple", { name = "my_addon.items.apple", icon = "heart", stack = 10, weight = 0.5, Use = function(ply) ... end })`, `PLib.Items.EnablePlayerInventories()`, then `PLib.Items.Of(ply):Add(A.Items.Id("apple"), 3)` on the server and `PLib.Items.Mine()` on the client.
- **integrations**: `PLib.Capability("economy", ply, "Add")` gives DarkRP, Helix, NutScript... or your own provider (`PLib.Capabilities.Provide`).
- **bases**: `PLib.Bases.Weapon("my_tool", { PLibName = "my_addon.tool", PLibPrimary = function(self) ... end })` and `PLib.Bases.Entity("my_box", { PLibUse = function(self, ply) ... end })`, both in a shared file.
- **screens**: give an entity `PLibScreen = { app = "my_addon.screen", w = 512, h = 320, scale = 0.1, pos = ..., ang = ... }` to show a web app on it, used with the crosshair and E.
- **http**: `A.Http.PostJSON(url, data)` from the server only, when the server owner enabled `p_lib.httpEnabled` and allowed the host in `p_lib.httpHosts`.

## 9. Tests

```lua
PLib.Test.Suite("my_addon", "shop.prices", { realm = "server", timeout = 10 }, function(t)
    t:Equal("price of 2", price(2), 100)
    local answer = t:Await(PLib.Async.Delay(0.1, "ok"))
end)
```

`p_lib test <filter> [server|client|all]` runs them in game (`p_lib.dev` privilege). The same suites run offline in the p_lib simulator (`tests/spec/lab_spec.lua` shows how), which is what `luajit tests/run.lua` does.

## 10. Release

1. `luajit tools/check.lua`: syntax, globals (only `PLib` may be written), banned APIs (`RunString`, `SendLua`, `net.ReadTable`...), line endings.
2. `luajit tests/run.lua`: every offline test and every suite of your addon in the simulator, if you wired it like `tests/spec/lab_spec.lua`.
3. `node web/build.mjs --check`: the generated web bundles match their sources.
4. Test on a real server, then create the `.gma` with `gmad.exe create -folder my_addon -out my_addon.gma` and upload it (gmpublisher, gmpublish).

Checklist for every new feature: an offline test if it is pure, a suite in the addon, a demo if it is visible, phrases in every language file.
