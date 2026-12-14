local A = PLib.Get("p_lib_lab")

A.Config.Define("flag", { category = "demo", type = "bool", default = true, replicated = true })
A.Config.Define("count", { category = "demo", type = "int", default = 3, min = 0, max = 10, replicated = true })
A.Config.Define("ratio", { category = "demo", type = "number", default = 0.5, min = 0, max = 1 })
A.Config.Define("title", { category = "demo", type = "string", maxLength = 32, default = "Lab", replicated = true })
A.Config.Define("mode", { category = "demo", type = "enum", values = { "alpha", "beta", "gamma" }, default = "alpha", replicated = true })
A.Config.Define("tags", { category = "demo", type = "list", of = { type = "string", maxLength = 16, pattern = "^[%w_]+$" }, maxItems = 8, default = { "a", "b" } })
A.Config.Define("weights", { category = "demo", type = "map", of = { type = "int", min = 0, max = 100 }, maxItems = 16, default = { red = 1 } })
A.Config.Define("accent", { category = "demo", type = "color", default = Color(124, 158, 255), replicated = true })
A.Config.Define("owner", { category = "demo", type = "steamid", default = "76561198000000001" })
A.Config.Define("spawn", { category = "demo", type = "vector", default = Vector(0, 0, 0), maxLength = 65536 })
A.Config.Define("profile", {
    category = "demo",
    type = "struct",
    fields = {
        name = { type = "string", maxLength = 16, default = "lab" },
        level = { type = "int", min = 1, max = 99, default = 1 },
    },
    default = { name = "lab", level = 1 },
})
A.Config.Define("demoEconomy", { category = "demo", type = "bool", default = false, replicated = true })
A.Config.OnChanged("demoEconomy", "p_lib_lab.capabilities", function() PLib.Capabilities.Refresh() end)

A.Prefs.Define("volume", { type = "number", default = 0.8, min = 0, max = 1, help = "p_lib Lab: demo volume (0 - 1)" })
A.Prefs.Define("compact", { type = "bool", default = false, help = "p_lib Lab: demo compact mode" })

A.Perm.Register("run", "superadmin", "Run the p_lib Lab tests and benchmarks")
A.Perm.Register("use", "user", "Use the p_lib Lab demos")

local ECHO = {
    { "u8", "u8" },
    { "i16", "i16" },
    { "b", "bool" },
    { "f", "float" },
    { "d", "double" },
    { "v", "vec" },
    { "a", "ang" },
    { "c", "color" },
    { "s", "str", 32 },
    { "sid", "steamid" },
    { "bin", "data", 64 },
    { "l", "list", { of = "u16", max = 8 } },
}

A.Net.RegisterRequest("echo", { privilege = "use", rate = { 10, 5 }, fields = ECHO, reply = ECHO })
A.Net.RegisterRequest("fail", { privilege = "use", rate = { 10, 5 } })
A.Net.RegisterRequest("secret", { privilege = "run", rate = { 10, 5 }, reply = { { "ok", "bool" } }, timeout = 3 })
A.Net.RegisterRequest("big", { privilege = "use", rate = { 4, 1 }, fields = { { "size", "u32", { max = 1048576 } }, { "seed", "u32" } }, reply = { { "crc", "u32" }, { "size", "u32" } } })

A.Net.Register("codecs", {
    dir = "toClient",
    fields = {
        { "u8", "u8" }, { "u16", "u16" }, { "u32", "u32" },
        { "i8", "i8" }, { "i16", "i16" }, { "i32", "i32" },
        { "b", "bool" }, { "f", "float" }, { "d", "double" },
        { "v", "vec" }, { "a", "ang" }, { "e", "ent" }, { "c", "color" },
        { "s", "str", 32 }, { "sid", "steamid" }, { "bin", "data", 64 },
        { "j", "json" }, { "l", "list", { of = "u8", max = 8 } },
    },
})
A.Net.Register("uploaded", { dir = "toClient", fields = { { "count", "u16" }, { "crc", "u32" } } })
A.Net.Register("denied", { dir = "toServer", privilege = "run", rate = { 2, 1 } })

A.Net.RegisterStream("big", { dir = "toClient", maxBytes = 1024 * 1024 })
A.Net.RegisterStream("upload", { dir = "toServer", maxBytes = 256 * 1024, privilege = "use", json = true })

local function binary()
    local bytes = {}
    for i = 0, 63 do bytes[#bytes + 1] = string.char(i) end
    return table.concat(bytes)
end

A.Sample = {
    u8 = 200, u16 = 54321, u32 = 4000000000,
    i8 = -100, i16 = -30000, i32 = -2000000000,
    b = true, f = 0.25, d = 1234567.890625,
    v = Vector(1.5, -2, 300), a = Angle(10, -20, 30), c = Color(10, 20, 30, 40),
    s = "héllo wörld", sid = "76561198000000042", bin = binary(),
    j = { list = { 1, 2, 3 }, nested = { ok = true } }, l = { 1, 2, 255 },
}

function A.BigPayload(size, seed)
    local rng = PLib.Random.New(seed)
    local parts = {}
    local alphabet = "abcdefghijklmnopqrstuvwxyz0123456789"
    local i = 0
    while i < size do
        local run = math.min(size - i, rng:Int(1, 40))
        local c = rng:Int(1, #alphabet)
        parts[#parts + 1] = string.rep(string.sub(alphabet, c, c), run)
        i = i + run
    end
    return table.concat(parts)
end

A.Commands.ChatAlias("lab")

A.Commands.Add("info", {
    privilege = "use",
    help = "commands.info",
    chat = { "labinfo" },
    run = function(ctx)
        for _, key in ipairs(A.Config.Keys()) do
            ctx:Print(string.format("%-28s %s", key, PLib.Config.Display(key, PLib.Config.Get(key))))
        end
        ctx:Reply("lab.info_done", { n = #A.Config.Keys() })
    end,
})

A.Commands.Add("args", {
    privilege = "use",
    help = "commands.args",
    args = {
        { "target", "player" },
        { "time", "duration", optional = true, default = 60, unit = "m" },
        { "count", "int", min = 1, max = 5, optional = true, default = 1 },
        { "flag", "bool", optional = true, default = false },
        { "mode", "enum", values = { "alpha", "beta", "gamma" }, optional = true, default = "alpha" },
        { "note", "rest", max = 120, optional = true, default = "" },
    },
    run = function(ctx, args)
        ctx:Reply("lab.args", {
            target = args.target:Nick(),
            time = PLib.Time.FormatDuration(args.time),
            count = args.count,
            flag = tostring(args.flag),
            mode = args.mode,
            note = args.note,
        })
    end,
})

A.Commands.Add("run", {
    privilege = "run",
    help = "commands.run",
    args = { { "filter", "string", max = 64, optional = true, default = "" }, { "where", "enum", values = { "server", "client", "all" }, optional = true, default = "all" } },
    run = function(ctx, args)
        local REALMS = { server = true, client = true, all = true }
        if REALMS[args.filter] and args.where == "all" then args.where, args.filter = args.filter, "" end
        local filter = "p_lib_lab/" .. args.filter
        if args.where ~= "client" then PLib.Test.RunServer(filter) end
        if args.where ~= "server" and ctx.actor ~= PLib.Console and IsValid(ctx.actor) then
            PLib.Net.Send("p_lib.test.run", { filter = filter }, ctx.actor)
        end
    end,
})
