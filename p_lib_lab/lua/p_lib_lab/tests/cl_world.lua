local A = PLib.Get("p_lib_lab")
local Suite = PLib.Test.Suite

local function waitFor(t, check, seconds)
    local deadline = SysTime() + seconds
    while not check() and SysTime() < deadline do t:Wait(0.1) end
    return check()
end

Suite("p_lib_lab", "client.state", { realm = "client", timeout = 10 }, function(t)
    local me = LocalPlayer()
    local reply = t:Await(A.Net.RequestAsync("world", { action = "state" }))
    t:Equal("server acknowledged", reply.value, "set")
    local arrived = waitFor(t, function() return PLib.State.Get(me, "p_lib_lab.score") == 42 end, 3)
    t:Check("public state received", arrived)
    t:Equal("own secret received", PLib.State.Get(me, "p_lib_lab.secret"), "s3cret")
    local staff = PLib.Perm.Has(me, "p_lib_lab.run")
    t:Equal("privileged state follows the privilege", PLib.State.Get(me, "p_lib_lab.staffnote"), staff and "note" or "")
    t:Equal("hidden state never sent", PLib.State.Get(me, "p_lib_lab.hidden"), false)
    t:Log("staff=%s", tostring(staff))
end)

Suite("p_lib_lab", "client.clock", { realm = "client", timeout = 15 }, function(t)
    if not PLib.Clock.synced then PLib.Clock.Sync(2) end
    t:Check("clock synced", waitFor(t, function() return PLib.Clock.synced end, 8))
    t:Check("offset is sane", math.abs(PLib.Clock.offset) < 120, PLib.Clock.offset)
    local reply = t:Await(A.Net.RequestAsync("world", { action = "countdown" }))
    t:Equal("countdown started", reply.value, "started")
    t:Check("countdown received", waitFor(t, function() return PLib.Clock.Remaining("p_lib_lab.test") ~= nil end, 3))
    local remaining = PLib.Clock.Remaining("p_lib_lab.test") or 0
    t:Check("countdown remaining", remaining > 25 and remaining <= 30, remaining)
end)

Suite("p_lib_lab", "client.chat", { realm = "client", timeout = 10 }, function(t)
    A.received.chats = {}
    t:Await(A.Net.RequestAsync("world", { action = "chat" }))
    t:Check("chat received", waitFor(t, function() return #A.received.chats > 0 end, 3))
    local chat = A.received.chats[1]
    t:Check("chat key", chat and chat.key == "world.chat" and chat.args.name == LocalPlayer():Nick())
end)

Suite("p_lib_lab", "client.input", { realm = "client" }, function(t)
    local I = PLib.Input
    t:Equal("default key", I.KeyFor(LocalPlayer(), "p_lib_lab.interact"), KEY_G or 17)
    t:Check("rebind", I.SetKey("p_lib_lab.interact", KEY_H or 18) and I.KeyFor(LocalPlayer(), "p_lib_lab.interact") == (KEY_H or 18))
    I.SetKey("p_lib_lab.interact", KEY_G or 17)
    t:Check("no hold in progress", I.HoldProgress() == nil)
end)

Suite("p_lib_lab", "client.free_spot", { realm = "client", timeout = 10 }, function(t)
    local reply = t:Await(A.Net.RequestAsync("world", { action = "spot" }))
    t:Check("server found a free spot near the player", reply.value ~= "none", reply.value)
end)
