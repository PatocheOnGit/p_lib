local A = PLib.Get("p_lib_lab")

A.Storage.Define("scores", {
    columns = {
        { "id", "integer", primary = true, auto = true },
        { "steamid", "text", notNull = true, size = 20 },
        { "name", "text", size = 64 },
        { "score", "integer", default = 0 },
        { "note", "text", long = true },
    },
    indexes = { { "steamid" } },
})

A.Net.Answer("echo", function(_, data)
    return true, data
end)

A.Net.Answer("fail", function()
    return false, "lab.refused"
end)

A.Net.Answer("secret", function()
    return true, { ok = true }
end)

A.Net.Answer("big", function(ply, data)
    local payload = A.BigPayload(data.size, data.seed)
    A.Net.Stream("big", payload, ply)
    return true, { crc = PLib.Serialize.CRC32(payload), size = #payload }
end)

A.Net.ReceiveStream("upload", function(ply, data)
    local items = type(data.items) == "table" and data.items or {}
    local text = util.TableToJSON(items) or ""
    A.Net.Send("uploaded", { count = math.min(#items, 65535), crc = PLib.Serialize.CRC32(text) }, ply)
end)

A.Net.Receive("denied", function(ply)
    A.Log.Warn("%s reached a privileged handler", ply:Nick())
end)

A.OnPlayerReady(function(ply)
    A.Net.Send("codecs", {
        u8 = A.Sample.u8, u16 = A.Sample.u16, u32 = A.Sample.u32,
        i8 = A.Sample.i8, i16 = A.Sample.i16, i32 = A.Sample.i32,
        b = A.Sample.b, f = A.Sample.f, d = A.Sample.d,
        v = A.Sample.v, a = A.Sample.a, e = ply, c = A.Sample.c,
        s = A.Sample.s, sid = A.Sample.sid, bin = A.Sample.bin,
        j = A.Sample.j, l = A.Sample.l,
    }, ply)
end)
