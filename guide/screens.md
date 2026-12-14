---
url: https://patocheongit.github.io/p_lib/guide/screens.md
description: >-
  Interactive web screens on Garry's Mod entities: a Preact app drawn in 3D2D,
  used with the crosshair and the use key, paused when far away.
---

# Screens on entities

Add `"screens"` to `uses` (it loads `web`). A screen is a web app rendered on an entity: players aim at it with the crosshair and press **E** to click.

```lua
PLib.Bases.Entity("my_terminal", {
    PLibModel = "models/props_lab/monitor01a.mdl",
    PLibScreen = function(self)
        return {
            app = "my_addon.terminal",
            w = 512, h = 320,                  -- page size in pixels
            scale = 0.1,                       -- world units per pixel
            pos = Vector(4, -25.6, 76),        -- top-left corner, relative to the entity
            ang = Angle(0, 90, 90),            -- faces the entity's forward side
            reach = 120,                       -- how far players can interact
            namespaces = { "my_addon" },
            handlers = { press = { fn = function() return A.Net.RequestAsync("press") end } },
            onReady = function(view, ent) view:Set("title", "Terminal") end,
        }
    end,
})
```

Or attach one yourself on the client: `PLib.Screens.Attach(ent, spec)`, `PLib.Screens.Detach(ent)`.

* Hover and clicks are simulated in the page: buttons, tabs and rows get a `pl-hover` class.
* Screens are drawn up to `p_lib.screensDistance` and refreshed at most `p_lib.screensFps` times per second; far screens are paused.
* A screen only loads its page when a player comes in range, at most `p_lib.screensMax` at once, and unloads it after `p_lib.screensUnload` seconds out of range. `onReady` runs again each time the page loads.
* No hook runs while no screen exists. Players can hide all screens with `p_lib_screens_disable`.
* Keep the page still at rest: a screen redraws its texture only at the configured rate.
