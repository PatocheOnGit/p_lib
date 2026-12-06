local Suite = PLib.Test.Suite

Suite("p_lib_lab", "kit.math", function(t)
    local M = PLib.Math
    t:Near("remap", M.Remap(5, 0, 10, 100, 200), 150)
    t:Near("smoothstep", M.Smoothstep(0, 1, 0.5), 0.5)
    t:Near("wrap angle", M.WrapAngle(270), -90)
    t:Near("angle delta", M.AngleDelta(350, 10), 20)
    t:Near("round to step", M.RoundTo(7.3, 0.5), 7.5)
    t:Near("percentile", M.Percentile({ 1, 2, 3, 4 }, 0.5), 2.5)
    t:Near("ease out quad", M.Ease.outQuad(0.5), 0.75)
    t:Near("css ease end", M.Ease.ease(1), 1)
    t:Near("css linear bezier", M.CubicBezier(0, 0, 1, 1)(0.3), 0.3, 1e-4)
    local value, velocity = 0, 0
    for _ = 1, 200 do value, velocity = M.SmoothDamp(value, 10, velocity, 0.2, 1 / 60) end
    t:Near("smooth damp converges", value, 10, 0.01)
end)

Suite("p_lib_lab", "kit.ds", function(t)
    local D = PLib.DS
    local lru = D.LRU(2)
    lru:Set("a", 1)
    lru:Set("b", 2)
    lru:Get("a")
    local evicted = lru:Set("c", 3)
    t:Equal("lru evicts least recent", evicted, "b")
    t:Equal("lru keys", lru:Keys(), { "c", "a" })
    local ring = D.Ring(3)
    for i = 1, 5 do ring:Push(i) end
    t:Equal("ring keeps newest", ring:ToList(), { 3, 4, 5 })
    local heap = D.Heap()
    for _, v in ipairs({ 5, 1, 4, 2, 3 }) do heap:Push(v) end
    local sorted = {}
    while heap:Size() > 0 do sorted[#sorted + 1] = heap:Pop() end
    t:Equal("heap order", sorted, { 1, 2, 3, 4, 5 })
    local dq = D.Deque()
    dq:PushBack(1)
    dq:PushFront(0)
    t:Check("deque", dq:PopFront() == 0 and dq:PopBack() == 1 and dq:Size() == 0)
    local pool = D.Pool(function() return {} end, function(o) o.used = nil end)
    local obj = pool:Acquire()
    obj.used = true
    pool:Release(obj)
    t:Check("pool reuses objects", pool:Acquire() == obj and obj.used == nil)
end)

Suite("p_lib_lab", "kit.text", function(t)
    local T = PLib.Text
    t:Equal("lower accents", T.Lower("ÉCOLE Ça"), "école ça")
    t:Equal("upper cyrillic", T.Upper("привет"), "ПРИВЕТ")
    t:Equal("fold", T.Fold("Crème Brûlée Œuf"), "creme brulee oeuf")
    t:Equal("sub", T.Sub("héllo", 2, 4), "éll")
    t:Check("fuzzy match", T.Fuzzy("cfg", "config") ~= nil and T.Fuzzy("xyz", "config") == nil)
    t:Equal("fuzzy prefers word starts", T.FuzzySearch("gp", { "group", "gpu", "get_players" })[1], "get_players")
    t:Equal("fuzzy prefers shorter on ties", T.FuzzySearch("tp", { "stop", "teleport", "top" })[1], "top")
    t:Equal("levenshtein", T.Levenshtein("kitten", "sitting"), 3)
    t:Equal("closest", T.Closest("teleprot", { "teleport", "kick", "ban" }), "teleport")
    t:Equal("escape html", T.EscapeHTML("<a href=\"x\">&</a>"), "&lt;a href=&quot;x&quot;&gt;&amp;&lt;/a&gt;")
    t:Equal("slug", T.Slug("Hôtel de Ville !"), "hotel-de-ville")
    t:Equal("truncate", T.Truncate("abcdef", 4), "abc\226\128\166")
end)

Suite("p_lib_lab", "kit.random", function(t)
    local a, b = PLib.Random.New(42), PLib.Random.New(42)
    local same = true
    for _ = 1, 50 do
        if a:NextUInt() ~= b:NextUInt() then same = false end
    end
    t:Check("same seed same sequence", same)
    t:Equal("matches the reference implementation", { PLib.Random.New(1):NextUInt(), PLib.Random.New("p_lib"):NextUInt(), PLib.Random.New(42):NextUInt() }, { 393288148, 2357990486, 660444221 })
    local rng = PLib.Random.New(7)
    local inRange = true
    for _ = 1, 500 do
        local v = rng:Int(3, 6)
        if v < 3 or v > 6 or v % 1 ~= 0 then inRange = false end
    end
    t:Check("int range", inRange)
    local floats = true
    for _ = 1, 300 do
        local unit, upTo, between = rng:Float(), rng:Float(10), rng:Float(-2, 2)
        if unit < 0 or unit >= 1 or upTo < 0 or upTo >= 10 or between < -2 or between >= 2 then floats = false end
    end
    t:Check("float ranges: (), (max), (min, max)", floats)
    local counts = { 0, 0 }
    for _ = 1, 2000 do
        local _, i = rng:Weighted({ { "a", 1 }, { "b", 3 } })
        counts[i] = counts[i] + 1
    end
    t:Check("weighted bias", counts[2] > counts[1] * 2, counts)
    local loot = PLib.Random.LootTable({ { item = "gold", weight = 1, min = 2, max = 2 } }, { rolls = 1 }):Roll(rng)
    t:Equal("loot", loot, { { item = "gold", count = 2 } })
end)

Suite("p_lib_lab", "kit.serialize", function(t)
    local S = PLib.Serialize
    t:Equal("js escapes", S.ToJS({ "</script>", "\226\128\168" }), "[\"\\u003c/script\\u003e\",\"\\u2028\"]")
    t:Check("js rejects nan", S.ToJS({ 0 / 0 }) == nil)
    t:Check("js rejects invalid utf8", S.ToJS("\255") == nil)
    local cyclic = {}
    cyclic.self = cyclic
    t:Check("js rejects cycles", S.ToJS(cyclic) == nil)
    t:Equal("js object", S.ToJS({ b = 1, a = true }), "{\"a\":true,\"b\":1}")
    t:Equal("base64", S.Base64Encode("hello!?"), "aGVsbG8hPw==")
    t:Equal("base64 roundtrip", S.Base64Decode(S.Base64Encode("\0\1\2\255")), "\0\1\2\255")
    t:Check("base64 invalid", S.Base64Decode("a$==") == nil)
    t:Equal("crc32 matches the engine", S.CRC32("The quick brown fox"), tonumber(util.CRC("The quick brown fox")))
    t:Check("json limits", S.DecodeJSON(string.rep("[", 40) .. string.rep("]", 40)) == nil)
end)

Suite("p_lib_lab", "kit.color", function(t)
    local C = PLib.Color
    local c = C.Hex("#3B82F6")
    t:Equal("hex", C.ToHex(c), "#3B82F6")
    t:Check("short hex", C.Hex("fff").r == 255)
    local back = C.FromOKLab(C.ToOKLab(c))
    t:Check("oklab roundtrip", math.abs(back.r - c.r) <= 1 and math.abs(back.g - c.g) <= 1 and math.abs(back.b - c.b) <= 1, back)
    local h, s, v = C.ToHSV(Color(255, 0, 0))
    t:Check("hsv", h == 0 and s == 1 and v == 1)
    t:Near("contrast black white", C.Contrast(Color(0, 0, 0), Color(255, 255, 255)), 21, 0.01)
    t:Equal("readable on yellow", C.ToHex(C.ReadableOn(Color(255, 220, 0))), "#111111")
    local p = C.Palette(c, "dark")
    t:Check("palette text readable", C.Contrast(p.text, p.bg) >= 7, C.Contrast(p.text, p.bg))
    t:Check("palette primary readable", C.Contrast(p.textOnPrimary, p.primary) >= 3, C.Contrast(p.textOnPrimary, p.primary))
end)

Suite("p_lib_lab", "kit.geom_vec", function(t)
    local G, V = PLib.Geom, PLib.Vec
    t:Check("point in polygon", G.PointInPolygon(1, 1, { 0, 0, 4, 0, 4, 4, 0, 4 }) and not G.PointInPolygon(5, 1, { 0, 0, 4, 0, 4, 4, 0, 4 }))
    t:Near("polygon area", G.PolygonArea({ 0, 0, 4, 0, 4, 4, 0, 4 }), 16)
    local x, y, w, h = G.RectIntersection(0, 0, 10, 10, 5, 5, 10, 10)
    t:Check("rect intersection", x == 5 and y == 5 and w == 5 and h == 5)
    t:Equal("convex hull", #G.ConvexHull({ 0, 0, 2, 0, 1, 1, 2, 2, 0, 2 }), 4)
    t:Near("ray plane", G.RayPlane(0, 0, 10, 0, 0, -1, 0, 0, 0, 0, 0, 1), 10)
    local out = Vector(0, 0, 0)
    V.Lerp(out, 0.5, Vector(0, 0, 0), Vector(10, 20, 30))
    t:Check("vec lerp in place", out.x == 5 and out.y == 10 and out.z == 15)
    local _, tt = V.ClosestPointOnSegment(out, Vector(5, 5, 0), Vector(0, 0, 0), Vector(10, 0, 0))
    t:Check("closest point", out.x == 5 and out.y == 0 and tt == 0.5)
    local low = V.LaunchAngles(1000, 500, 0, 600)
    t:Check("launch angle", low ~= nil and low > 0 and low < math.pi / 4)
    local aim, time = V.LeadTarget(Vector(0, 0, 0), Vector(0, 0, 0), Vector(100, 0, 0), Vector(0, 100, 0), 1000)
    t:Check("lead target", aim ~= nil and time > 0 and aim.y > 0)
    local path = V.Path({ Vector(0, 0, 0), Vector(100, 0, 0), Vector(200, 0, 0) })
    path:At(path:Length() / 2, out)
    t:Near("path middle", out.x, 100, 2)
end)

Suite("p_lib_lab", "kit.progression", function(t)
    local P = PLib.Progression
    local linear = P.Curve({ type = "linear", base = 100, step = 50 })
    t:Equal("linear xp", linear:XpFor(3), 250)
    t:Equal("linear level", linear:LevelFor(260), 3)
    local level, into, needed = linear:Progress(260)
    t:Check("progress", level == 3 and into == 10 and needed == 200)
    local table_curve = P.Curve({ type = "table", thresholds = { 0, 10, 30, 70 } })
    t:Equal("table curve", table_curve:LevelFor(35), 3)
    t:Equal("nice", P.RoundNice(1234), 1200)
end)

Suite("p_lib_lab", "kit.time_format", function(t)
    local Ti, F = PLib.Time, PLib.Format
    t:Equal("duration", Ti.ParseDuration("1h30m"), 5400)
    t:Equal("french units", Ti.ParseDuration("2j"), 172800)
    t:Equal("perm", Ti.ParseDuration("perm"), Ti.PERMANENT)
    t:Check("invalid", Ti.ParseDuration("10x") == nil)
    t:Equal("minutes default", Ti.ParseDuration("5", "m"), 300)
    t:Equal("clock", Ti.Clock(3725), "1:02:05")
    t:Equal("number en", F.Number(1234567.891, 2, "en"), "1,234,567.89")
    t:Equal("number fr", F.Number(-1234.5, 1, "fr"), "-1\226\128\175234,5")
    t:Equal("number with -0 decimals", F.Number(12.4, -0, "en"), "12")
    t:Equal("number with negative or fractional decimals", F.Number(12.46, -3, "en") .. " " .. F.Number(12.46, 1.9, "en"), "12 12.5")
    t:Equal("compact", F.Compact(1500, "en"), "1.5k")
    t:Equal("percent fr", F.Percent(0.25, 0, "fr"), "25\194\160%")
end)

Suite("p_lib_lab", "kit.async", { timeout = 5 }, function(t)
    local As = PLib.Async
    local value = t:Await(As.Delay(0.05, 42))
    t:Equal("await delay", value, 42)
    local all = t:Await(As.All({ As.Resolve(1), As.Delay(0.01, 2), 3 }))
    t:Equal("all", all, { 1, 2, 3 })
    local ok, err = pcall(function() t:Await(As.Reject("nope")) end)
    t:Check("await rejection throws", not ok and tostring(err) == "nope", err)
    local chained = t:Await(As.Resolve(2):Then(function(v) return v * 5 end))
    t:Equal("then", chained, 10)
end)
