local Suite = PLib.Test.Suite

Suite("p_lib_lab", "world.spatial", function(t)
    local grid = PLib.Spatial.Grid(64)
    grid:Insert("a", 0, 0, 0)
    grid:Insert("b", 100, 0, 0)
    grid:Insert("c", 1000, 1000, 0)
    local near = grid:Query(10, 0, 0, 120)
    table.sort(near)
    t:Equal("query radius", near, { "a", "b" })
    grid:Update("b", 2000, 0, 0)
    t:Equal("update moves", grid:Query(10, 0, 0, 120), { "a" })
    grid:Remove("a")
    t:Equal("remove", grid:Count(), 2)
    t:Equal("negative cells", #grid:Query(1990, -5, 0, 20), 1)
end)

Suite("p_lib_lab", "world.zones_shapes", function(t)
    local Z = PLib.Zones
    Z.Define("p_lib_lab.test.box", { type = "box", min = Vector(10, 10, 10), max = Vector(-10, -10, -10) }, { track = false })
    Z.Define("p_lib_lab.test.sphere", { type = "sphere", center = Vector(0, 0, 0), radius = 5 }, { track = false })
    Z.Define("p_lib_lab.test.prism", { type = "prism", points = { 0, 0, 20, 0, 20, 20 }, zMin = 0, zMax = 10 }, { track = false })
    t:Check("box (corners normalized)", Z.Contains("p_lib_lab.test.box", Vector(9, -9, 0)))
    t:Check("sphere", Z.Contains("p_lib_lab.test.sphere", Vector(3, 3, 0)) and not Z.Contains("p_lib_lab.test.sphere", Vector(4, 4, 0)))
    t:Check("prism inside", Z.Contains("p_lib_lab.test.prism", Vector(15, 5, 5)))
    t:Check("prism outside triangle", not Z.Contains("p_lib_lab.test.prism", Vector(5, 15, 5)))
    t:Check("prism height", not Z.Contains("p_lib_lab.test.prism", Vector(15, 5, 11)))
    local at = Z.At(Vector(1, 1, 1))
    t:Check("zones at a point", #at >= 2)
    t:Throws("unknown shape", function() Z.Define("p_lib_lab.test.bad", { type = "cone" }) end, "unknown shape")
    for _, id in ipairs({ "p_lib_lab.test.box", "p_lib_lab.test.sphere", "p_lib_lab.test.prism" }) do Z.Remove(id) end
end)

Suite("p_lib_lab", "world.chat_parse", function(t)
    local parts = PLib.Chat.Parse("[c=primary]{name}[/c] says [c=#FF0000]hi[/c]!", { name = "[c=#00FF00]Evil[/c]" })
    t:Equal("segments", #parts, 4)
    t:Equal("arguments cannot inject colors", parts[1].text, "[c=#00FF00]Evil[/c]")
    t:Check("named color", parts[1].color ~= nil and parts[1].color.r == PLib.Chat.palette.primary.r)
    t:Check("hex color", parts[3].color.r == 255 and parts[3].color.g == 0)
    t:Check("reset", parts[2].color == nil and parts[4].color == nil and parts[4].text == "!")
    t:Equal("plain text", PLib.Chat.Parse("hello", {})[1].text, "hello")
end)

Suite("p_lib_lab", "world.clock_pure", function(t)
    local C = PLib.Clock
    t:Check("parse hh:mm", select(1, C.ParseHHMM("20:05")) == 20 and C.ParseHHMM("24:00") == nil and C.ParseHHMM("8:5") == nil)
    local base = os.time({ year = 2026, month = 12, day = 4, hour = 19, min = 0, sec = 0 })
    t:Equal("later today", C.NextDaily("20:00", base) - base, 3600)
    t:Equal("tomorrow", C.NextDaily("18:00", base) - base, 23 * 3600)
end)

Suite("p_lib_lab", "world.screen_math", function(t)
    local W = PLib.World3D
    local x, y, angle, on = W.EdgePoint(500, 300, true, 1000, 600, 20)
    t:Check("on screen", on and x == 500 and y == 300 and angle == nil)
    x, y, angle, on = W.EdgePoint(2000, 300, true, 1000, 600, 20)
    t:Check("clamped right", not on and x == 980 and math.abs(y - 300) < 1e-6 and math.abs(angle) < 1e-6)
    x, y = W.EdgePoint(2000, 300, false, 1000, 600, 20)
    t:Check("behind is mirrored", x == 20)
    t:Equal("fade full", W.FadeAlpha(100, 1000), 255)
    t:Equal("fade none", W.FadeAlpha(1000, 1000), 0)
    t:Equal("orbit points", #PLib.Camera.OrbitPoints(Vector(0, 0, 0), 100, 50, 8), 9)
end)

Suite("p_lib_lab", "world.audio_rules", function(t)
    local Au = PLib.Audio
    t:Check("valid sound", Au.IsValidPath("buttons/button14.wav"))
    t:Check("parent folders refused", not Au.IsValidPath("../cfg/server.cfg.wav"))
    t:Check("other extensions refused", not Au.IsValidPath("maps/x.bsp"))
    t:Check("urls refused without allowlist", not Au.IsAllowedURL("https://example.com/a.mp3"))
    t:Check("http refused", not Au.IsAllowedURL("http://example.com/a.mp3"))
end)

Suite("p_lib_lab", "world.state_rules", function(t)
    local S = PLib.State
    t:Check("all visible", S.CanSee("viewer", "owner", "p_lib_lab.score"))
    t:Check("self only", S.CanSee("same", "same", "p_lib_lab.secret") and not S.CanSee("viewer", "owner", "p_lib_lab.secret"))
    t:Check("none", not S.CanSee("same", "same", "p_lib_lab.hidden"))
    if CLIENT or not IsValid(player.GetBots and player.GetBots()[1]) then return end
    local bot = player.GetBots()[1]
    t:Check("privilege state hidden from its own owner without the privilege", bot:IsSuperAdmin() or not S.CanSee(bot, bot, "p_lib_lab.staffnote"))
    t:Throws("vector states refused", function() S.Define("p_lib_lab.vec", { type = "vector", default = Vector(0, 0, 0) }) end, "vector states")
    t:Check("input action has a userinfo key", PLib.Input.actions["p_lib_lab.interact"].convar == "plab_key_interact")
end)
