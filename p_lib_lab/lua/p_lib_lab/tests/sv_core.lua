local A = PLib.Get("p_lib_lab")
local Suite, Async = PLib.Test.Suite, PLib.Async

local function storage(method, ...)
    return Async.Wrap(PLib.Storage[method], ...)
end

Suite("p_lib_lab", "server.config", { realm = "server" }, function(t)
    local key = "p_lib_lab.count"
    t:Check("set valid", PLib.Config.Set(key, 7, PLib.Console))
    t:Equal("get after set", A.Config.Get("count"), 7)
    local rows = t:Await(storage("Select", "p_lib_config", { where = { key = key } }))
    t:Check("persisted", rows[1] and string.find(rows[1].value, "7", 1, true) ~= nil, rows)
    t:Check("reject out of range", not PLib.Config.Set(key, 11, PLib.Console))
    t:Check("reject wrong type", not PLib.Config.Set(key, "7", PLib.Console))
    t:Check("reject bad struct", not PLib.Config.Set("p_lib_lab.profile", { name = "x", level = 200 }, PLib.Console))
    t:Check("color set", PLib.Config.Set("p_lib_lab.accent", { r = 1, g = 2, b = 3, a = 4 }, PLib.Console) and A.Config.Get("accent").a == 4)
    local changed
    A.Config.OnChanged("count", "lab.test", function(after, before) changed = { after, before } end)
    PLib.Config.Reset(key, PLib.Console)
    t:Equal("listener saw the reset", changed, { 3, 7 })
    t:Equal("reset to default", A.Config.Get("count"), 3)
    PLib.Config.Reset("p_lib_lab.accent", PLib.Console)
    local after = t:Await(storage("Select", "p_lib_config", { where = { key = key } }))
    t:Equal("reset deletes the row", #after, 0)
end)

Suite("p_lib_lab", "server.storage", { realm = "server" }, function(t)
    local tbl = A.Storage.Table("scores")
    local nasty = "'; DROP TABLE plab_scores; --"
    local id = t:Await(storage("Insert", tbl, { steamid = "76561198000000042", name = nasty, score = 5, note = "100% _real_" }))
    t:Check("insert returns id", type(id) == "number" and id > 0, id)
    local rows = t:Await(storage("Select", tbl, { where = { id = id } }))
    t:Equal("injection stored literally", rows[1] and rows[1].name, nasty)
    t:Equal("default applied", rows[1] and rows[1].score, 5)
    local found = t:Await(storage("Select", tbl, { where = { note = { "contains", "0% _r" } } }))
    t:Check("contains escapes % and _", #found >= 1)
    local none = t:Await(storage("Select", tbl, { where = { note = { "contains", "0%_r" } } }))
    t:Equal("contains is literal", #none, 0)
    local updated = t:Await(storage("Update", tbl, { id = id }, { score = 9 }))
    t:Equal("update count", updated, 1)
    local count = t:Await(storage("Count", tbl, { score = { ">=", 9 }, id = id }))
    t:Equal("count", count, 1)
    local ok = pcall(function() t:Await(storage("Select", tbl, { where = { evil = 1 } })) end)
    t:Check("unknown column rejected", not ok)
    ok = pcall(function() t:Await(storage("Delete", tbl, {})) end)
    t:Check("delete without condition rejected", not ok)
    ok = pcall(function() t:Await(storage("Select", tbl, { limit = 5000 })) end)
    t:Check("limit capped", not ok)
    ok = pcall(function() t:Await(storage("Select", tbl, { order = { "score; DROP", "asc" } })) end)
    t:Check("order column checked", not ok)
    local deleted = t:Await(storage("Delete", tbl, { id = id }))
    t:Equal("delete", deleted, 1)
end)

Suite("p_lib_lab", "server.perm", { realm = "server" }, function(t)
    t:Check("console has everything", PLib.Perm.Has(PLib.Console, "p_lib_lab.run"))
    for _, ply in ipairs(player.GetBots and player.GetBots() or {}) do
        if not ply:IsAdmin() then
            t:Check("bot can use", PLib.Perm.Has(ply, "p_lib_lab.use"))
            t:Check("bot cannot run", not PLib.Perm.Has(ply, "p_lib_lab.run"))
            t:Check("bot cannot edit config", not PLib.Perm.Has(ply, "p_lib_lab.config"))
            break
        end
    end
    t:Check("unknown privilege denied to players", #PLib.Perm.PlayersWith("p_lib_lab.does_not_exist") == 0)
end)

Suite("p_lib_lab", "server.commands", { realm = "server" }, function(t)
    local C = PLib.Commands
    local args, err = C.Parse({ { "time", "duration" }, { "n", "int", min = 1, max = 5 }, { "mode", "enum", values = { "a", "b" } }, { "flag", "bool" }, { "rest", "rest" } }, { "2h", "3", "b", "on", "hello", "world" })
    t:Check("parse", args and args.time == 7200 and args.n == 3 and args.mode == "b" and args.flag == true and args.rest == "hello world", err)
    local _, rangeErr = C.Parse({ { "n", "int", min = 1, max = 5 } }, { "9" })
    t:Equal("range error", rangeErr, "commands.out_of_range")
    local _, missing = C.Parse({ { "target", "player" } }, {})
    t:Equal("missing", missing, "commands.missing_arg")
    local target, tokens = C.ParseChat("!lab info")
    t:Check("chat alias", target and target.command == "p_lib_lab" and tokens[1] == "info")
    target = C.ParseChat("/labinfo")
    t:Check("chat word", target and target.sub == "info")
    t:Check("normal chat untouched", C.ParseChat("hello lab") == nil)
    local bot = player.GetBots and player.GetBots()[1]
    if IsValid(bot) then
        t:Check("find by partial name", C.FindPlayer(string.sub(bot:Nick(), 2, 4)) ~= nil or #player.GetBots() > 1)
        t:Check("find by userid", C.FindPlayer("#" .. bot:UserID()) == bot)
        if PLib.Util.IsSteamID64(bot:SteamID64()) then t:Check("find by steamid", C.FindPlayer(bot:SteamID64()) == bot) end
    end
    t:Check("run as console", C.Run("p_lib_lab", PLib.Console, { "info" }))
end)

Suite("p_lib_lab", "server.scheduler", { realm = "server", timeout = 10 }, function(t)
    local total = 0
    local done = Async.Promise()
    local job = PLib.Scheduler.Run("p_lib_lab.test", function(j)
        for i = 1, 1000 do
            total = total + i
            if i % 100 == 0 then j:Yield() end
        end
        return total
    end, { onDone = function(result) done:Resolve(result) end })
    t:Check("job runs over several frames", job.steps <= 1)
    t:Equal("job result", t:Await(done), 500500)
    t:Check("job finished", not PLib.Scheduler.IsRunning("p_lib_lab.test"))
end)

Suite("p_lib_lab", "server.capabilities", { realm = "server" }, function(t)
    PLib.Config.Set("p_lib_lab.demoEconomy", true, PLib.Console)
    local provider = PLib.Capabilities.Get("economy")
    t:Check("drop-in provider active", provider ~= nil)
    if provider and provider.id == "p_lib_lab.demo" then
        t:Equal("money uses the provider", PLib.Format.Money(1000, "en"), "1,000 Lab$")
    end
    PLib.Config.Reset("p_lib_lab.demoEconomy", PLib.Console)
    local after = PLib.Capabilities.Get("economy")
    t:Check("provider disabled", after == nil or after.id ~= "p_lib_lab.demo")
end)
