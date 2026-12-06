---
url: https://patocheongit.github.io/p_lib/examples/zone-hud.md
description: >-
  Example: a Garry's Mod capture zone with per-player points and a HUD drawn
  only while the player is inside, using p_lib zones and player state.
---

# Zone with a HUD

A capture zone: players inside earn points; each player sees their own score, drawn only while they are inside.

```lua
-- manifest: uses = { "ui", "world" }, files = { "sh_capture.lua", "sv_capture.lua", "cl_capture.lua" }
```

```lua
-- lua/capture/sh_capture.lua
PLib.State.Define("capture.points", { type = "int", min = 0, max = 1000000, default = 0, visibility = "self" })
PLib.State.Define("capture.inside", { type = "bool", default = false, visibility = "self" })
```

```lua
-- lua/capture/sv_capture.lua
local A = PLib.Get("capture")
local State, Zones = PLib.State, PLib.Zones

A.Config.Define("center", { category = "zone", type = "vector", default = Vector(0, 0, 0) })
A.Config.Define("radius", { category = "zone", type = "int", default = 300, min = 50, max = 4000 })

local function define()
    Zones.Define("capture.point", { type = "sphere", center = A.Config.Get("center"), radius = A.Config.Get("radius") })
end
hook.Add("PLib.Ready", "capture", define)
A.Config.OnChanged("center", "capture", define)
A.Config.OnChanged("radius", "capture", define)

Zones.On("enter", "capture", function(ply, zone) if zone.id == "capture.point" then State.Set(ply, "capture.inside", true) end end)
Zones.On("leave", "capture", function(ply, zone) if zone.id == "capture.point" then State.Set(ply, "capture.inside", false) end end)

timer.Create("capture.score", 1, 0, function()
    for _, ply in ipairs(Zones.PlayersIn("capture.point")) do
        State.Set(ply, "capture.points", State.Get(ply, "capture.points") + 1)
    end
end)
```

```lua
-- lua/capture/cl_capture.lua
local A = PLib.Get("capture")
local UI = PLib.UI
local S, Draw, Theme, Fonts = UI.S, UI.Draw, UI.Theme, UI.Fonts

local function paint()
    local ply = LocalPlayer()
    local text = A.L("hud.points", { n = PLib.State.Get(ply, "capture.points") })
    local font = Fonts.Get("lg", "semibold")
    local w = Draw.TextSize(text, font) + S(24)
    Draw.Box(ScrW() / 2 - w / 2, S(20), w, S(40), Theme.Color("surface"), S(8))
    Draw.Text(text, font, ScrW() / 2, S(40), Theme.Color("text"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

-- The HUD hook exists only while the player is inside: nothing runs the rest of the time.
hook.Add("PLib.State.OnChanged", "capture", function(ply, key, value)
    if ply ~= LocalPlayer() or key ~= "capture.inside" then return end
    if value then hook.Add("HUDPaint", "capture", paint) else hook.Remove("HUDPaint", "capture") end
end)
```

```lua
-- lua/capture/lang/en.lua
return { hud = { points = { one = "{n} point", other = "{n} points" } } }
```

Other players never receive your score (`visibility = "self"`); switch to `"all"` for a scoreboard, or `"nearby"` with a `radius` to show it to players around you.
