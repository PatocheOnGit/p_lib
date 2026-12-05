local Test = { suites = {}, order = {} }
PLib.Test = Test

local Async, Util, Net = PLib.Async, PLib.Util, PLib.Net

PLib.Perm.Register("p_lib.dev", "superadmin", "Run p_lib tests and benchmarks")

Net.Register("p_lib.test.run", { dir = "toClient", fields = { { "filter", "str", 64 } } })
Net.Register("p_lib.test.report", {
    dir = "toServer",
    rate = { 20, 4 },
    privilege = "p_lib.dev",
    fields = {
        { "suite", "str", 96 },
        { "passed", "u16" },
        { "failed", "u16" },
        { "failures", "list", { of = "str", max = 40, item = { max = 240, raw = true } } },
        { "done", "bool" },
    },
})

local REALMS = { server = true, client = true, shared = true }

function Test.Suite(ns, name, opts, fn)
    if type(opts) == "function" then opts, fn = {}, opts end
    opts = opts or {}
    local realm = opts.realm or "shared"
    assert(REALMS[realm], "Test.Suite: realm must be server, client or shared")
    local id = ns .. "/" .. name
    if not Test.suites[id] then Test.order[#Test.order + 1] = id end
    Test.suites[id] = { id = id, ns = ns, name = name, realm = realm, timeout = opts.timeout or 15, fn = fn }
end

local T = {}
T.__index = T

local function show(v)
    if type(v) == "string" then return string.format("%q", v) end
    if type(v) == "table" then
        local ok, json = pcall(util.TableToJSON, v)
        return ok and json or tostring(v)
    end
    return tostring(v)
end

function T:Check(label, condition, detail)
    if condition then
        self.passed = self.passed + 1
    else
        self.failed = self.failed + 1
        self.failures[#self.failures + 1] = label .. (detail ~= nil and (" (" .. show(detail) .. ")") or "")
    end
    return condition and true or false
end

function T:Equal(label, got, expected)
    return self:Check(label, Util.Equal(got, expected), "got " .. show(got) .. ", expected " .. show(expected))
end

function T:Near(label, got, expected, epsilon)
    return self:Check(label, type(got) == "number" and math.abs(got - expected) <= (epsilon or 1e-6), "got " .. show(got) .. ", expected " .. show(expected))
end

function T:Throws(label, fn, pattern)
    local ok, err = pcall(fn)
    local matched = not ok and (not pattern or string.find(tostring(err), pattern, 1, true) ~= nil)
    return self:Check(label, matched, ok and "did not throw" or tostring(err))
end

function T:Await(promise)
    return Async.Await(promise)
end

function T:Wait(seconds)
    return Async.Await(Async.Delay(seconds))
end

function T:Log(fmt, ...)
    self.notes[#self.notes + 1] = select("#", ...) > 0 and string.format(fmt, ...) or fmt
end

local function realmMatches(suite)
    if suite.realm == "shared" then return true end
    return (suite.realm == "server") == (SERVER == true)
end

function Test.Select(filter)
    local list = {}
    for _, id in ipairs(Test.order) do
        local suite = Test.suites[id]
        if realmMatches(suite) and (not filter or filter == "" or filter == "all" or string.find(id, filter, 1, true)) then
            list[#list + 1] = suite
        end
    end
    return list
end

local function runSuite(suite)
    local t = setmetatable({ passed = 0, failed = 0, failures = {}, notes = {}, suite = suite }, T)
    local task = Async.Run(function()
        suite.fn(t)
        return t
    end)
    return Async.Timeout(task, suite.timeout, "timeout after " .. suite.timeout .. " s"):Then(function() return t end, function(err)
        t.failed = t.failed + 1
        t.failures[#t.failures + 1] = "error: " .. tostring(err)
        return t
    end)
end

function Test.Run(filter, onSuite)
    local suites = Test.Select(filter)
    local summary = { passed = 0, failed = 0, suites = #suites, failures = {} }
    local index = 0
    return Async.Promise(function(resolve)
        local function nextSuite()
            index = index + 1
            local suite = suites[index]
            if not suite then return resolve(summary) end
            runSuite(suite):Then(function(t)
                summary.passed = summary.passed + t.passed
                summary.failed = summary.failed + t.failed
                for _, failure in ipairs(t.failures) do summary.failures[#summary.failures + 1] = suite.id .. ": " .. failure end
                if onSuite then Util.Protect("test reporter", onSuite, suite, t) end
                nextSuite()
            end)
        end
        nextSuite()
    end)
end

local function printSuite(prefix, suite, t)
    MsgC(t.failed == 0 and Color(90, 220, 120) or Color(255, 90, 90), "[p_lib test] ", color_white,
        string.format("%s%s: %d passed, %d failed\n", prefix, suite.id, t.passed, t.failed))
    for _, failure in ipairs(t.failures) do print("[p_lib test]     FAIL " .. failure) end
    for _, note in ipairs(t.notes) do print("[p_lib test]     " .. note) end
end

if SERVER then
    function Test.RunServer(filter)
        return Test.Run(filter, function(suite, t) printSuite("server ", suite, t) end):Then(function(summary)
            print(string.format("[p_lib test] DONE server %d suites, %d passed, %d failed", summary.suites, summary.passed, summary.failed))
            return summary
        end)
    end

    Net.Receive("p_lib.test.report", function(ply, data)
        local who = ply:Nick() .. " (" .. ply:SteamID64() .. ")"
        if data.done then
            print(string.format("[p_lib test] DONE client %s %d passed, %d failed", who, data.passed, data.failed))
            return
        end
        print(string.format("[p_lib test] client %s %s: %d passed, %d failed", who, data.suite, data.passed, data.failed))
        for _, failure in ipairs(data.failures) do print("[p_lib test]     FAIL " .. failure) end
    end)

    PLib.Self.Commands.Add("test", {
        privilege = "@p_lib.dev",
        help = "commands.help.test",
        args = { { "filter", "string", max = 64, optional = true, default = "all" }, { "where", "enum", values = { "server", "client", "all" }, optional = true, default = "all" } },
        run = function(ctx, args)
            if args.where ~= "client" then Test.RunServer(args.filter) end
            if args.where ~= "server" and ctx.actor ~= PLib.Console and IsValid(ctx.actor) then
                Net.Send("p_lib.test.run", { filter = args.filter }, ctx.actor)
            end
        end,
    })
else
    local function report(data)
        Net.SendToServer("p_lib.test.report", data)
    end

    function Test.RunClient(filter)
        return Test.Run(filter, function(suite, t)
            printSuite("client ", suite, t)
            local failures = {}
            for i = 1, math.min(#t.failures, 40) do failures[i] = Util.Utf8Truncate(t.failures[i], 240) end
            report({ suite = suite.id, passed = t.passed, failed = t.failed, failures = failures, done = false })
        end):Then(function(summary)
            print(string.format("[p_lib test] DONE client %d suites, %d passed, %d failed", summary.suites, summary.passed, summary.failed))
            report({ suite = "", passed = math.min(summary.passed, 65535), failed = math.min(summary.failed, 65535), failures = {}, done = true })
            return summary
        end)
    end

    Net.Receive("p_lib.test.run", function(data)
        Test.RunClient(data.filter)
    end)
end
