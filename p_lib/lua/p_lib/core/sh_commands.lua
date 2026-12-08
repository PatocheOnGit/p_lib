local Commands = { roots = {}, chat = {} }
PLib.Commands = Commands

local Util, Net, Perm = PLib.Util, PLib.Net, PLib.Perm
local NAME_PATTERN = "^[%a][%w_]*$"
local ARG_TYPES = { player = true, steamid = true, int = true, number = true, string = true, rest = true, duration = true, bool = true, enum = true }

local limiter = PLib.RateLimit.New(8, 2)

Net.Register("p_lib.cmd", { dir = "toServer", rate = { 8, 2 }, fields = { { "command", "str", { max = 32, pattern = NAME_PATTERN } }, { "line", "str", { max = 400, raw = true } } } })

local function root(command)
    local r = Commands.roots[command]
    assert(r, "Commands: unknown command " .. tostring(command))
    return r
end

function Commands.FindPlayer(text, actor)
    text = Util.Trim(tostring(text or ""))
    if text == "" then return nil, "commands.no_player" end
    if (text == "^" or text == "@me") and IsValid(actor) and actor ~= PLib.Console then return actor end
    local userid = string.match(text, "^#(%d+)$")
    if userid then
        local ply = Player(tonumber(userid))
        if IsValid(ply) then return ply end
        return nil, "commands.no_player"
    end
    local sid = Util.ToSteamID64(text)
    if sid then
        local ply = player.GetBySteamID64(sid)
        if IsValid(ply) then return ply end
        return nil, "commands.no_player"
    end
    local folded = PLib.Text.Fold(text)
    local exact, partial = nil, {}
    for _, ply in player.Iterator() do
        local name = PLib.Text.Fold(ply:Nick())
        if name == folded then
            if exact then return nil, "commands.ambiguous" end
            exact = ply
        elseif string.find(name, folded, 1, true) then
            partial[#partial + 1] = ply
        end
    end
    if exact then return exact end
    if #partial == 1 then return partial[1] end
    if #partial > 1 then return nil, "commands.ambiguous" end
    return nil, "commands.no_player"
end

local BOOLS = { ["1"] = true, ["true"] = true, on = true, yes = true, oui = true, ["0"] = false, ["false"] = false, off = false, no = false, non = false }

local function parseArg(spec, token, actor)
    local kind = spec[2]
    if kind == "player" then
        local ply, err = Commands.FindPlayer(token, actor)
        if not ply then return nil, err end
        return ply
    elseif kind == "steamid" then
        local sid = Util.ToSteamID64(token)
        if not sid then return nil, "commands.bad_steamid" end
        return sid
    elseif kind == "int" or kind == "number" then
        local n = tonumber(token)
        if not PLib.Math.IsFinite(n) or (kind == "int" and n % 1 ~= 0) then return nil, "commands.bad_number" end
        if (spec.min and n < spec.min) or (spec.max and n > spec.max) then return nil, "commands.out_of_range" end
        return n
    elseif kind == "string" or kind == "rest" then
        local clean = Util.Sanitize(token, spec.max or 255)
        if not clean then return nil, "commands.bad_text" end
        return clean
    elseif kind == "duration" then
        local seconds = PLib.Time.ParseDuration(token, spec.unit)
        if not seconds then return nil, "commands.bad_duration" end
        return seconds
    elseif kind == "bool" then
        local value = BOOLS[string.lower(token)]
        if value == nil then return nil, "commands.bad_bool" end
        return value
    elseif kind == "enum" then
        token = string.lower(token)
        for _, v in ipairs(spec.values) do
            if v == token then return v end
        end
        return nil, "commands.bad_choice"
    end
    return nil, "commands.bad_args"
end

function Commands.Parse(specs, tokens, actor)
    local out, i = {}, 1
    for index, spec in ipairs(specs or {}) do
        local name, token = spec[1], tokens[i]
        if spec[2] == "rest" then
            local rest = {}
            for j = i, #tokens do rest[#rest + 1] = tokens[j] end
            token = #rest > 0 and table.concat(rest, " ") or nil
            i = #tokens + 1
        else
            i = i + 1
        end
        if token == nil or token == "" then
            if not spec.optional then return nil, "commands.missing_arg", { arg = name, position = index } end
            out[name] = Util.Copy(spec.default)
        else
            local value, err = parseArg(spec, token, actor)
            if value == nil then return nil, err, { arg = name, value = token } end
            out[name] = value
        end
    end
    return out
end

local Context = {}
Context.__index = Context

function Context:Reply(key, args, kind)
    local actor = self.actor
    if actor == PLib.Console or not IsValid(actor) then
        print("[" .. self.ns .. "] " .. PLib.I18n.T(self.ns, key, args))
    elseif SERVER then
        PLib.Notify(actor, self.ns, key, args, kind)
    else
        PLib.Notify(self.ns, key, args, kind)
    end
end

function Context:Print(text)
    local actor = self.actor
    if SERVER and actor ~= PLib.Console and IsValid(actor) then
        actor:PrintMessage(HUD_PRINTCONSOLE, text)
    else
        print(text)
    end
end

local function canRun(spec, actor)
    if not spec.privilege then return true end
    return Perm.Has(actor, spec.privilege)
end

function Commands.Run(command, actor, tokens, source)
    local r = Commands.roots[command]
    if not r then return false end
    local subName = string.lower(tokens[1] or "help")
    local spec = r.subs[subName]
    local ctx = setmetatable({ actor = actor, ns = r.ns, command = command, sub = subName, source = source or "console" }, Context)
    if not spec then
        ctx:Reply("commands.unknown", { command = command, sub = subName }, PLib.NOTIFY_ERROR)
        return false
    end
    if not canRun(spec, actor) then
        ctx:Reply("commands.denied", nil, PLib.NOTIFY_ERROR)
        return false
    end
    local rest = {}
    for i = 2, #tokens do rest[#rest + 1] = tokens[i] end
    local args, err, errArgs = Commands.Parse(spec.args, rest, actor)
    if not args then
        ctx:Reply(err, errArgs, PLib.NOTIFY_ERROR)
        if spec.usage then ctx:Print(command .. " " .. subName .. " " .. spec.usage) end
        return false
    end
    ctx.args = args
    local ok, failure = xpcall(spec.run, debug.traceback, ctx, args)
    if not ok then
        PLib.Log.Error("command %s %s failed: %s", command, subName, failure)
        ctx:Reply("commands.failed", nil, PLib.NOTIFY_ERROR)
        return false
    end
    return true
end

local function usage(spec)
    local parts = {}
    for _, arg in ipairs(spec.args or {}) do
        parts[#parts + 1] = (arg.optional and "[" or "<") .. arg[1] .. (arg.optional and "]" or ">")
    end
    return table.concat(parts, " ")
end

local function helpSub(r)
    return {
        realm = "shared",
        run = function(ctx)
            ctx:Print(r.command .. ":")
            for _, name in ipairs(r.order) do
                local spec = r.subs[name]
                if canRun(spec, ctx.actor) then
                    local description = spec.help and PLib.I18n.T(r.ns, spec.help) or ""
                    ctx:Print(string.format("  %-28s %s", name .. " " .. usage(spec), description))
                end
            end
        end,
    }
end

local function autocomplete(r)
    return function(cmd, argStr)
        local typed = string.lower(Util.Trim(argStr or ""))
        local out = {}
        for _, name in ipairs(r.order) do
            if string.sub(name, 1, #typed) == typed then out[#out + 1] = cmd .. " " .. name end
        end
        return out
    end
end

function Commands.Root(command, ns)
    assert(type(command) == "string" and string.find(command, NAME_PATTERN), "Commands.Root: invalid command name")
    local r = Commands.roots[command]
    if r then return r end
    r = { command = command, ns = ns, subs = {}, order = {} }
    Commands.roots[command] = r
    r.subs.help = helpSub(r)
    r.order[1] = "help"
    concommand.Add(command, function(ply, _, args, argStr)
        local actor = IsValid(ply) and ply or PLib.Console
        -- args gets split on ":" by the engine (SteamIDs, URLs)
        local tokens = type(argStr) == "string" and Util.SplitArgs(argStr) or args
        if SERVER then
            if actor ~= PLib.Console and not limiter:Take(actor) then return end
            Commands.Run(command, actor, tokens, "console")
            return
        end
        local subName = string.lower(tokens[1] or "help")
        local spec = r.subs[subName]
        if spec and (spec.realm == "client" or spec.realm == "shared") then
            Commands.Run(command, LocalPlayer(), tokens, "console")
        else
            local line = type(argStr) == "string" and Util.Trim(argStr) or table.concat(args, " ")
            Net.SendToServer("p_lib.cmd", { command = command, line = Util.Utf8Truncate(line, 400) })
        end
    end, autocomplete(r), "p_lib command for " .. ns)
    return r
end

function Commands.Add(command, sub, spec)
    local r = root(command)
    assert(type(sub) == "string" and string.find(sub, NAME_PATTERN), "Commands.Add: invalid subcommand name")
    assert(type(spec.run) == "function", "Commands.Add: run function required")
    spec.realm = spec.realm or "server"
    for _, arg in ipairs(spec.args or {}) do
        assert(type(arg[1]) == "string" and ARG_TYPES[arg[2]], "Commands.Add: invalid argument spec in " .. sub)
    end
    spec.usage = spec.usage or usage(spec)
    sub = string.lower(sub)
    if not r.subs[sub] then r.order[#r.order + 1] = sub end
    r.subs[sub] = spec
    for _, word in ipairs(spec.chat or {}) do
        Commands.chat[string.lower(word)] = { command = command, sub = sub }
    end
end

function Commands.ChatAlias(command, word)
    root(command)
    assert(type(word) == "string" and string.find(word, NAME_PATTERN), "Commands.ChatAlias: invalid word")
    Commands.chat[string.lower(word)] = { command = command }
end

if SERVER then
    Net.Receive("p_lib.cmd", function(ply, data)
        if not Commands.roots[data.command] then return end
        Commands.Run(data.command, ply, Util.SplitArgs(data.line), "console")
    end)

    function Commands.ParseChat(text)
        local Config = PLib.Config
        if not Config.Get("p_lib.chatCommands") then return nil end
        text = Util.Trim(text or "")
        for _, prefix in ipairs(Config.Get("p_lib.chatPrefixes")) do
            if prefix ~= "" and string.sub(text, 1, #prefix) == prefix then
                local tokens = Util.SplitArgs(string.sub(text, #prefix + 1))
                local word = tokens[1] and string.lower(tokens[1])
                local target = word and Commands.chat[word]
                if target then
                    if target.sub then
                        tokens[1] = target.sub
                    else
                        table.remove(tokens, 1)
                    end
                    return target, tokens
                end
            end
        end
    end

    hook.Add("PlayerSay", "PLib.Commands", function(ply, text)
        local target, tokens = Commands.ParseChat(text)
        if not target then return end
        if not limiter:Take(ply) then return "" end
        Commands.Run(target.command, ply, tokens, "chat")
        return ""
    end)
end
