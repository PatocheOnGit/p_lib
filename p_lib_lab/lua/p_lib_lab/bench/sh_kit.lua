local A = PLib.Get("p_lib_lab")
local Bench = PLib.Bench

local function run()
    local M, C, T, S, R = PLib.Math, PLib.Color, PLib.Text, PLib.Serialize, PLib.Random
    local accent = Color(59, 130, 246)
    local rng = R.New(1)
    local out = Vector(0, 0, 0)
    local a, b = Vector(1, 2, 3), Vector(4, 5, 6)
    local payload = { name = "bench", list = { 1, 2, 3, 4, 5 }, nested = { ok = true, text = "héllo" } }
    local words = {}
    for i = 1, 200 do words[i] = "command_" .. i end
    local results = {
        realm = SERVER and "server" or "client",
        lerp = Bench.Measure(function() M.Lerp(0.5, 0, 10) end, 20000),
        smoothDamp = Bench.Measure(function() M.SmoothDamp(0, 10, 0, 0.2, 0.016) end, 20000),
        bezier = Bench.Measure(M.Ease.ease, 20000),
        vecLerpInPlace = Bench.Measure(function() PLib.Vec.Lerp(out, 0.5, a, b) end, 20000),
        vecLerpAlloc = Bench.Measure(function() local _ = a + (b - a) * 0.5 end, 20000),
        oklabMix = Bench.Measure(function() C.Mix(accent, color_white or Color(255, 255, 255), 0.3) end, 2000),
        palette = Bench.Measure(function() C.Palette(accent, "dark") end, 200),
        fold = Bench.Measure(function() T.Fold("Crème Brûlée") end, 5000),
        fuzzy200 = Bench.Measure(function() T.FuzzySearch("cmd1", words, nil, 10) end, 50),
        toJS = Bench.Measure(function() S.ToJS(payload) end, 2000),
        tableToJSON = Bench.Measure(function() util.TableToJSON(payload) end, 2000),
        crc32_1k = Bench.Measure(function() S.CRC32(string.rep("a", 1024)) end, 200),
        random = Bench.Measure(function() rng:Next() end, 20000),
        i18n = Bench.Measure(function() A.L("lab.players", { n = 3 }) end, 5000),
    }
    Bench.Report("kit." .. results.realm, results)
end

A.Commands.Add("bench_kit", {
    realm = "shared",
    privilege = "run",
    help = "commands.bench",
    run = function() run() end,
})
