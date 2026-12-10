---
url: https://patocheongit.github.io/p_lib/guide/testing.md
description: >-
  Test Garry's Mod addons with p_lib: in-game test suites, an offline GMod
  simulator for LuaJIT, benchmarks and a static Lua check.
---

# Testing

Add `"dev"` to `uses` and put your suites in a `tests/` folder listed in `files`.

```lua
-- lua/my_addon/tests/sh_prices.lua
local A = PLib.Get("my_addon")

PLib.Test.Suite("my_addon", "prices", function(t)
    t:Equal("two apples", price("apple", 2), 10)
    t:Near("discount", applyDiscount(10, 0.15), 8.5)
    t:Throws("unknown item", function() price("nothing", 1) end, "unknown item")
end)

PLib.Test.Suite("my_addon", "server.storage", { realm = "server", timeout = 10 }, function(t)
    local id = t:Await(PLib.Async.Promise(function(resolve)
        A.Storage.Insert("orders", { steamid = "76561198000000001", total = 5 }, resolve)
    end))
    t:Check("inserted", type(id) == "number", id)
end)
```

| Method | Checks |
|---|---|
| `t:Check(label, condition, detail)` | a condition ; `detail` is printed on failure |
| `t:Equal(label, got, expected)` | deep equality |
| `t:Near(label, got, expected, epsilon)` | numbers |
| `t:Throws(label, fn, pattern)` | `fn` raises an error (matching `pattern`) |
| `t:Await(promise)` | waits for a promise inside the suite |
| `t:Wait(seconds)`, `t:Log(fmt, ...)` | |

Suites without `realm` run on both sides. Run them in game with `p_lib test my_addon [server|client|all]` (privilege `p_lib.dev`); results are printed in the console of the server too.

## Offline

p_lib's repository contains a Garry's Mod simulator (`tests/mocks/`): realms, net, timers, hooks, players, entities, files, panels. `luajit tests/run.lua` boots p_lib and the Lab inside it and runs every suite on a server and on clients, plus specs written directly against the simulator (`tests/spec/*.lua`).

For your own addon, write specs in `tests/spec/*_spec.lua` and run them from the addon's folder, with p_lib next to it:

```
luajit ../p_lib/tests/run.lua --addon .
```

```lua
-- my_addon/tests/spec/shop_spec.lua
local helpers = require("helpers")

describe("shop", function()
    it("sells an apple", function()
        local w, PLib = helpers.world()               -- p_lib and your addon, server and clients
        local ply = w:AddPlayer({ name = "Alice" })
        w:Advance(1)
        expect(PLib.Get("my_addon") ~= nil):toBe(true)
        helpers.noFailures(w)                          -- Lua errors, errors p_lib caught and logged, addons that failed to load
    end)
end)
```

## Benchmarks

```lua
local result = PLib.Bench.Measure(function() expensive() end, 1000)   -- 5 batches of 1000 calls
PLib.Bench.Report("my_addon.expensive", result)                       -- { iterations, us = median microseconds per call, best }
```

## Static check

`luajit tools/check.lua` checks every Lua file of the repository: syntax, no global but `PLib` written, banned APIs (`RunString`, `CompileString`, `SendLua`, `BroadcastLua`, `net.ReadTable`, `net.ReadType`, `SetAllowLua(true)`, NW2 variables...), no BOM, no CRLF, no control characters.

For your addon: `luajit ../p_lib/tools/check.lua --root lua`. Add `--global MyAddon` if it writes its own global, and `--allow http.Fetch=cl_file.lua` for a deliberate exception in one file.
