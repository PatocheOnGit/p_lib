local A = PLib.Get("p_lib_lab")
local Suite, Async = PLib.Test.Suite, PLib.Async

local function waitFor(t, check, seconds)
    local deadline = SysTime() + seconds
    while not check() and SysTime() < deadline do t:Wait(0.1) end
    return check()
end

Suite("p_lib_lab", "client.codecs", { realm = "client" }, function(t)
    local d = A.received.codecs
    if not t:Check("codecs message received", d ~= nil) then return end
    local s = A.Sample
    t:Check("unsigned", d.u8 == s.u8 and d.u16 == s.u16 and d.u32 == s.u32, d)
    t:Check("signed", d.i8 == s.i8 and d.i16 == s.i16 and d.i32 == s.i32)
    t:Check("bool", d.b == true)
    t:Near("float", d.f, s.f)
    t:Near("double", d.d, s.d, 1e-6)
    t:Check("vector", math.abs(d.v.x - s.v.x) < 0.1 and math.abs(d.v.z - s.v.z) < 0.1, d.v)
    t:Check("angle", math.abs(d.a.p - s.a.p) < 0.1 and math.abs(d.a.r - s.a.r) < 0.1)
    t:Check("entity", d.e == LocalPlayer())
    t:Check("color", d.c.r == 10 and d.c.a == 40)
    t:Equal("utf8 string", d.s, s.s)
    t:Equal("steamid", d.sid, s.sid)
    t:Equal("binary data", d.bin, s.bin)
    t:Equal("json", d.j, s.j)
    t:Equal("list", d.l, s.l)
end)

Suite("p_lib_lab", "client.requests", { realm = "client", timeout = 15 }, function(t)
    local payload = {}
    for k, v in pairs(A.Sample) do payload[k] = v end
    payload.l = { 1, 2, 65535 }
    local reply = t:Await(A.Net.RequestAsync("echo", payload))
    t:Check("echo int", reply.u8 == payload.u8 and reply.i16 == payload.i16)
    t:Equal("echo string", reply.s, payload.s)
    t:Equal("echo data", reply.bin, payload.bin)
    t:Equal("echo list", reply.l, payload.l)
    t:Check("echo color", reply.c.g == 20)
    local ok, err = pcall(function() t:Await(A.Net.RequestAsync("fail", {})) end)
    t:Check("refusal reaches the client", not ok and err == "lab.refused", err)
    local allowed = PLib.Perm.Has(LocalPlayer(), "p_lib_lab.run")
    local okSecret, secret = pcall(function() return t:Await(A.Net.RequestAsync("secret", {}, 3)) end)
    if allowed then
        t:Check("privileged request answered", okSecret and secret.ok == true, secret)
    else
        t:Check("privileged request refused right away", not okSecret and secret == "denied", secret)
    end
end)

Suite("p_lib_lab", "client.streams", { realm = "client", timeout = 40 }, function(t)
    A.received.big = nil
    local size = 300000
    local reply = t:Await(A.Net.RequestAsync("big", { size = size, seed = 7 }))
    t:Equal("server size", reply.size, size)
    local arrived = waitFor(t, function() return A.received.big ~= nil end, 30)
    if t:Check("download stream arrived", arrived) then
        t:Equal("download length", #A.received.big, size)
        t:Equal("download crc", PLib.Serialize.CRC32(A.received.big), reply.crc)
    end
    A.received.uploaded = nil
    local items = {}
    for i = 1, 2000 do items[i] = "item_" .. i end
    A.Net.StreamToServer("upload", { items = items })
    local uploaded = waitFor(t, function() return A.received.uploaded ~= nil end, 20)
    if t:Check("upload acknowledged", uploaded) then
        t:Equal("upload count", A.received.uploaded.count, #items)
        t:Equal("upload crc", A.received.uploaded.crc, PLib.Serialize.CRC32(util.TableToJSON(items)))
    end
end)

Suite("p_lib_lab", "client.sync", { realm = "client" }, function(t)
    t:Check("replicated config", A.Config.Get("title") ~= nil and A.Config.Get("mode") ~= nil)
    t:Check("server language known", PLib.Config.Get("p_lib.language") ~= nil)
    t:Check("own privileges received", PLib.Perm.Has(LocalPlayer(), "p_lib_lab.use"))
    t:Check("language resolved", type(PLib.I18n.GetLanguage()) == "string")
    local before = A.Prefs.Get("volume")
    local written = A.Prefs.Set("volume", 0.3)
    t:Check("archived pref writable from Lua (update 2026-09)", written and math.abs(A.Prefs.Get("volume") - 0.3) < 1e-6, A.Prefs.Get("volume"))
    A.Prefs.Set("volume", before)
end)
