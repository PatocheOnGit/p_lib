local A = PLib.Get("p_lib_lab")
local W, Camera, Effects, Clock, Trace = PLib.World3D, PLib.Camera, PLib.Effects, PLib.Clock, PLib.Trace

A.received.chats = A.received.chats or {}

hook.Add("PLib.Chat.Show", "p_lib_lab", function(ns, key, args)
    if ns == "p_lib_lab" then A.received.chats[#A.received.chats + 1] = { key = key, args = args } end
end)

hook.Add("HUDPaint", "p_lib_lab.countdown", function()
    local remaining = Clock.Remaining("p_lib_lab.demo")
    if not remaining or remaining <= 0 then return end
    draw.SimpleTextOutlined(A.L("world.countdown_hud", { time = PLib.Time.Clock(math.ceil(remaining)) }), "DermaLarge", ScrW() / 2, ScrH() * 0.12, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0, 200))
end)

local function command(name, run)
    A.Commands.Add(name, { realm = "client", privilege = "use", help = "commands.demo", run = run })
end

command("demo_marker", function()
    local tr = Trace.Eye(LocalPlayer(), 8192)
    W.Marker("p_lib_lab.marker", { pos = Vector(tr.HitPos.x, tr.HitPos.y, tr.HitPos.z + 16), label = A.L("world.marker"), color = A.Config.Get("accent") })
end)

command("demo_label", function()
    local tr = Trace.Eye(LocalPlayer(), 1024)
    local target = IsValid(tr.Entity) and not tr.Entity:IsWorld() and tr.Entity or LocalPlayer()
    W.Label("p_lib_lab.label", {
        ent = target,
        offset = Vector(0, 0, target:OBBMaxs().z + 12),
        text = function() return A.L("world.label", { score = PLib.State.Get(target, "p_lib_lab.score") }) end,
        maxDistance = 1200,
    })
end)

command("demo_camera", function()
    Camera.Orbit(LocalPlayer(), { radius = 220, height = 90, duration = 6 })
end)

command("demo_effects", function()
    local tr = Trace.Eye(LocalPlayer(), 512)
    Effects.Burst(tr.HitPos, { count = 40 })
    Effects.Flash(Color(255, 255, 255, 120), 0.3)
    Effects.Vignette(Color(0, 0, 0, 220), 2)
    Camera.Shake(4, 30, 0.6)
end)

command("demo_clear_client", function()
    W.RemoveMarker("p_lib_lab.marker")
    W.RemoveLabel("p_lib_lab.label")
    Camera.Stop(true)
end)
