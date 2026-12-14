local Addons, Config, I18n, Util = PLib.Addons, PLib.Config, PLib.I18n, PLib.Util

local S = PLib.Self or Addons.Context({ id = "p_lib", prefix = "p_lib", name = "p_lib", version = PLib.VERSION, root = "p_lib/", command = "p_lib" })
PLib.Self = S

local languages = {}
for _, entry in ipairs(I18n.Languages()) do languages[#languages + 1] = entry.code end

S.Config.Define("language", { category = "general", type = "enum", values = languages, default = "en", replicated = true })
S.Config.Define("useGameLanguage", { category = "general", type = "bool", default = false, replicated = true })
PLib.Prefs.Define("p_lib_language", { type = "string", maxLength = 16, pattern = "^[%a%-_]*$", default = "", category = "general", widget = "language", help = "p_lib: interface language (empty = server language)" })
S.Config.Define("chatCommands", { category = "general", type = "bool", default = true })
S.Config.Define("chatPrefixes", { category = "general", type = "list", of = { type = "string", maxLength = 2, pattern = "^%p+$" }, maxItems = 4, default = { "!", "/" } })
S.Config.Define("contentDelivery", { category = "content", type = "enum", values = { "workshop", "none" }, default = "workshop" })
S.Config.Define("workshopId", { category = "content", type = "string", maxLength = 20, pattern = "^%d*$", default = "" })
S.Config.Define("permissionOverrides", {
    category = "security",
    type = "map",
    keys = { type = "string", maxLength = 96, pattern = "^[%a][%w_]*%.[%w_%.]+$" },
    of = { type = "enum", values = { "user", "admin", "superadmin", "nobody" } },
    maxItems = 256,
    default = {},
})
S.Config.Define("streamChunksPerSecond", { category = "network", type = "int", default = 8, min = 1, max = 64 })

S.Perm.Register("status", "admin", "See the p_lib status (addons, versions, storage)")

local function reply(ctx, text)
    ctx:Print(text)
end

S.Commands.Add("status", {
    privilege = "status",
    help = "commands.help.status",
    run = function(ctx)
        reply(ctx, string.format("p_lib %s | %s | storage: %s | CAMI: %s | net messages: %d | config keys: %d",
            PLib.VERSION, Util.Platform(), SERVER and tostring(PLib.Storage.sharedName) or "-", PLib.Perm.UsesCAMI() and "yes" or "no",
            Util.Count(PLib.Net.messages), #Config.order))
        for _, entry in ipairs(Addons.Status()) do
            reply(ctx, string.format("  %-24s %-10s %-8s %6.1f ms  %s", entry.id, entry.version, entry.state, entry.ms, entry.reason or ""))
        end
        for _, issue in ipairs(Addons.problems) do
            reply(ctx, "  ! " .. tostring(issue.id) .. ": " .. issue.text)
        end
    end,
})

local function report()
    local lines = {}
    local function add(fmt, ...) lines[#lines + 1] = select("#", ...) > 0 and string.format(fmt, ...) or fmt end
    local function installed(name)
        return util.IsBinaryModuleInstalled and util.IsBinaryModuleInstalled(name) and "yes" or "no"
    end
    local modules = Util.SortedKeys(PLib.LoadedModules or {})
    local content = Util.SortedKeys(PLib.Content and PLib.Content.items or {})
    add("p_lib report, %s", os.date("%Y-%m-%d %H:%M"))
    add("p_lib %s (%s) | GMod %s %s | %s", PLib.VERSION, tostring(PLib.Build), tostring(VERSIONSTR or VERSION or "?"), tostring(BRANCH or ""), Util.Platform())
    add("gamemode %s | map %s | players %d/%d | uptime %d min",
        engine and engine.ActiveGamemode and engine.ActiveGamemode() or "?", game.GetMap and game.GetMap() or "?",
        player.GetCount and player.GetCount() or #player.GetAll(), game.MaxPlayers and game.MaxPlayers() or 0, math.floor(CurTime() / 60))
    add("storage %s | CAMI %s | language %s (game language %s)", tostring(PLib.Storage and PLib.Storage.sharedName or "-"),
        PLib.Perm.UsesCAMI() and "yes" or "no", tostring(Config.Get("p_lib.language")), Config.Get("p_lib.useGameLanguage") and "on" or "off")
    add("modules %s", #modules > 0 and table.concat(modules, ", ") or "-")
    add("binary modules: mysqloo %s, reqwest %s, chttp %s", installed("mysqloo"), installed("reqwest"), installed("chttp"))
    if PLib.Http and PLib.Http.Backend then
        add("http %s, backend %s", Config.Get("p_lib.httpEnabled") and "on" or "off", tostring(select(2, PLib.Http.Backend())))
    end
    add("workshop content %s", #content > 0 and table.concat(content, ", ") or "none")
    add("addons:")
    for _, entry in ipairs(Addons.Status()) do
        add("  %-24s %-10s %-8s %6.1f ms  %s", entry.id, entry.version, entry.state, entry.ms, entry.reason or "")
    end
    if PLib.Integrations and PLib.Integrations.Status then
        local active = {}
        for _, entry in ipairs(PLib.Integrations.Status()) do
            if entry.active then active[#active + 1] = entry.id end
        end
        add("integrations %s", #active > 0 and table.concat(active, ", ") or "-")
    end
    add("problems: %d", #Addons.problems)
    for _, issue in ipairs(Addons.problems) do add("  ! %s: %s", tostring(issue.id), issue.text) end
    return lines
end

PLib.Report = report

S.Commands.Add("report", {
    privilege = "status",
    help = "commands.help.report",
    run = function(ctx)
        local lines = report()
        for _, line in ipairs(lines) do ctx:Print(line) end
        file.CreateDir("p_lib")
        file.Write("p_lib/report.txt", table.concat(lines, "\n") .. "\n")
        ctx:Print("saved to garrysmod/data/p_lib/report.txt")
    end,
})

S.Commands.Add("boot", {
    realm = "shared",
    privilege = "status",
    help = "commands.help.boot",
    args = { { "count", "int", min = 1, max = 200, optional = true, default = 15 } },
    run = function(ctx, args)
        local timings = PLib.Loader.timings
        reply(ctx, string.format("p_lib %s (%s): %.1f ms", PLib.VERSION, SERVER and "server" or "client", timings.total or 0))
        for _, entry in ipairs(timings.phases) do reply(ctx, string.format("  %-22s %7.1f ms", entry.name, entry.ms)) end
        local files = {}
        for i, entry in ipairs(timings.files) do files[i] = entry end
        table.sort(files, function(a, b) return a.ms > b.ms end)
        for i = 1, math.min(args.count, #files) do reply(ctx, string.format("  %7.2f ms  %s", files[i].ms, files[i].path)) end
    end,
})

S.Commands.Add("version", {
    realm = "shared",
    help = "commands.help.version",
    run = function(ctx) reply(ctx, "p_lib " .. PLib.VERSION) end,
})

S.Commands.Add("config", {
    help = "commands.help.config",
    args = { { "key", "string", max = 96, optional = true }, { "value", "rest", max = 8000, optional = true } },
    run = function(ctx, args)
        if not args.key then
            for _, key in ipairs(Config.order) do
                if Config.CanEdit(ctx.actor, key) then
                    reply(ctx, string.format("%-40s %s%s", key, Config.Display(key, Config.Get(key)), Config.IsDefault(key) and "" or "  *"))
                end
            end
            return
        end
        if not Config.defs[args.key] or not Config.CanEdit(ctx.actor, args.key) then return ctx:Reply("config.unknown_key", { key = args.key }, PLib.NOTIFY_ERROR) end
        if not args.value then return reply(ctx, args.key .. " = " .. Config.Display(args.key, Config.Get(args.key))) end
        local parsed = util.JSONToTable("[" .. args.value .. "]")
        local value = args.value
        if parsed ~= nil and parsed[1] ~= nil then
            value = parsed[1]
            if not PLib.Schema.Check(Config.defs[args.key], value) and PLib.Schema.Check(Config.defs[args.key], args.value) then value = args.value end
        end
        local ok, reason = Config.Set(args.key, value, ctx.actor)
        if not ok then return ctx:Reply(reason, { key = args.key }, PLib.NOTIFY_ERROR) end
        reply(ctx, args.key .. " = " .. Config.Display(args.key, Config.Get(args.key)))
    end,
})

S.Commands.Add("config_reset", {
    help = "commands.help.config_reset",
    args = { { "key", "string", max = 96 } },
    run = function(ctx, args)
        if not Config.defs[args.key] or not Config.CanEdit(ctx.actor, args.key) then return ctx:Reply("config.unknown_key", { key = args.key }, PLib.NOTIFY_ERROR) end
        Config.Reset(args.key, ctx.actor)
        reply(ctx, args.key .. " = " .. Config.Display(args.key, Config.Get(args.key)))
    end,
})

S.Commands.Add("languages", {
    realm = "shared",
    help = "commands.help.languages",
    run = function(ctx)
        for _, entry in ipairs(I18n.Languages()) do reply(ctx, entry.code .. "  " .. entry.name) end
    end,
})

if SERVER then
    hook.Add("PLib.PlayerReady", "PLib.Problems", function(ply)
        if #Addons.problems == 0 or not ply:IsSuperAdmin() then return end
        PLib.Notify(ply, "p_lib", "addons.problems", { n = #Addons.problems }, PLib.NOTIFY_WARNING)
    end)
end
