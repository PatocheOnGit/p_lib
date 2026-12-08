local fs = require("fs")
local json = require("json")
local Bits = require("mocks.bits")
local M3 = require("mocks.math3d")

local Realm = {}
Realm.__index = Realm

local STD = {
    "assert", "error", "ipairs", "next", "pairs", "pcall", "rawequal", "rawget", "rawset", "select",
    "setmetatable", "getmetatable", "tonumber", "tostring", "type", "unpack", "xpcall", "string", "table",
    "math", "os", "debug", "coroutine", "bit", "collectgarbage", "require",
}

local FCVAR = {
    FCVAR_NONE = 0, FCVAR_UNREGISTERED = 1, FCVAR_GAMEDLL = 4, FCVAR_CLIENTDLL = 8, FCVAR_PROTECTED = 32,
    FCVAR_SPONLY = 64, FCVAR_ARCHIVE = 128, FCVAR_NOTIFY = 256, FCVAR_USERINFO = 512, FCVAR_CHEAT = 16384,
    FCVAR_REPLICATED = 8192,
}

local function concat(...)
    local parts = {}
    for i = 1, select("#", ...) do
        local v = select(i, ...)
        if type(v) ~= "table" then parts[#parts + 1] = tostring(v) end
    end
    return table.concat(parts)
end

local function dirname(path) return path:match("^(.*/)") or "" end
local function basename(path) return path:match("([^/]*)$") end

local NULL = setmetatable({
    IsValid = function() return false end,
    EntIndex = function() return 0 end,
    IsPlayer = function() return false end,
}, { __tostring = function() return "[NULL Entity]" end })

local function isValid(object)
    if not object then return false end
    local fn = type(object) == "table" and object.IsValid
    if not fn then return false end
    return fn(object) == true
end

local CRC = {}
for i = 0, 255 do
    local c = i
    for _ = 1, 8 do
        if bit.band(c, 1) == 1 then c = bit.bxor(bit.rshift(c, 1), 0xEDB88320) else c = bit.rshift(c, 1) end
    end
    CRC[i] = c
end

local function crc32(s)
    local crc = -1
    for i = 1, #s do crc = bit.bxor(bit.rshift(crc, 8), CRC[bit.band(bit.bxor(crc, s:byte(i)), 0xFF)]) end
    crc = bit.bnot(crc)
    if crc < 0 then crc = crc + 4294967296 end
    return crc
end

local function compress(s)
    local out, i, n = { "MZ" }, 1, #s
    while i <= n do
        local c = s:sub(i, i)
        local j = i
        while j < n and j - i < 254 and s:sub(j + 1, j + 1) == c do j = j + 1 end
        local run = j - i + 1
        if run >= 4 or c == "\255" then
            out[#out + 1] = "\255" .. c .. string.char(run)
        else
            out[#out + 1] = string.rep(c, run)
        end
        i = j + 1
    end
    return table.concat(out)
end

local function decompress(s, maxSize)
    if s:sub(1, 2) ~= "MZ" then return nil end
    local out, size, i, n = {}, 0, 3, #s
    while i <= n do
        local c = s:sub(i, i)
        if c == "\255" then
            local ch, run = s:sub(i + 1, i + 1), s:byte(i + 2)
            if not run then return nil end
            out[#out + 1] = string.rep(ch, run)
            size = size + run
            i = i + 3
        else
            out[#out + 1] = c
            size = size + 1
            i = i + 1
        end
        if maxSize and size > maxSize then return nil end
    end
    return table.concat(out)
end

function Realm.new(world, isServer, owner)
    local self = setmetatable({
        world = world,
        server = isServer,
        owner = owner,
        name = isServer and "server" or ("client:" .. owner.name),
        hooks = {},
        timers = {},
        simple = {},
        receivers = {},
        commands = {},
        data = {},
        logs = {},
        stack = {},
        cvarCallbacks = {},
        received = {},
        notices = {},
        sounds = {},
        gameUI = {},
    }, Realm)
    local base = {}
    for _, name in ipairs(STD) do base[name] = _G[name] end
    for k, v in pairs(FCVAR) do base[k] = v end
    -- GMod extends math and table: copies, so the host Lua stays untouched.
    base.math = setmetatable({
        Clamp = function(v, lo, hi) return math.min(math.max(v, lo), hi) end,
        Round = function(v, d) local m = 10 ^ (d or 0) return math.floor(v * m + 0.5) / m end,
    }, { __index = math })
    base.table = setmetatable({
        HasValue = function(t, v) for _, x in pairs(t) do if x == v then return true end end return false end,
        Count = function(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end,
    }, { __index = table })
    base.istable = function(v) return type(v) == "table" end
    base.isfunction = function(v) return type(v) == "function" end
    base.isstring = function(v) return type(v) == "string" end
    base.isnumber = function(v) return type(v) == "number" end
    base.isbool = function(v) return type(v) == "boolean" end
    local env = setmetatable({}, { __index = base })
    env._G = env
    self.base, self.env = base, env
    self:installCore(base)
    self:installHook(base)
    self:installTimer(base)
    self:installNet(base)
    self:installConVars(base)
    self:installFiles(base)
    self:installPlayers(base)
    self:installWorld(base)
    local stored = { weapons = {}, entities = {} }
    self.registered = stored
    base.weapons = {
        Register = function(t, class) t.ClassName = class stored.weapons[class] = t end,
        GetStored = function(class) return stored.weapons[class] end,
        Get = function(class) return stored.weapons[class] end,
    }
    base.scripted_ents = {
        Register = function(t, class) t.ClassName = class stored.entities[class] = { t = t } end,
        GetStored = function(class) return stored.entities[class] end,
        Get = function(class) return stored.entities[class] and stored.entities[class].t end,
    }
    if isServer then self:installServer(base) else self:installClient(base) end
    return self
end

function Realm:log(text)
    self.logs[#self.logs + 1] = text
    self.world:log(self.name, text)
end

function Realm:installCore(base)
    local world = self.world
    base.SERVER, base.CLIENT = self.server, not self.server
    base.NULL = NULL
    base.IsValid = isValid
    base.Vector, base.Angle = M3.Vector, M3.Angle
    local rawType = type
    local PlayerMeta = require("mocks.player")
    base.type = function(v)
        local mt = getmetatable(v)
        if mt == M3.VectorMeta then return "Vector" end
        if mt == M3.AngleMeta then return "Angle" end
        if mt == PlayerMeta then return "Player" end
        return rawType(v)
    end
    base.isvector = function(v) return getmetatable(v) == M3.VectorMeta end
    base.Color = function(r, g, b, a) return { r = r, g = g, b = b, a = a or 255 } end
    base.color_white = base.Color(255, 255, 255)
    base.color_black = base.Color(0, 0, 0)
    base.color_transparent = base.Color(255, 255, 255, 0)
    base.isentity = function(v) return v == NULL or (type(v) == "table" and type(v.EntIndex) == "function") end
    base.FrameNumber = function() return math.floor(world.time * 66) end
    base.GetTimeoutInfo = function()
        local timeout = world.timeout or {}
        return timeout[1] == true, timeout[2] or 0
    end
    base.GetHostName = function() return world.hostname or "Garry's Mod" end
    base.RunGameUICommand = function(command) self.gameUI[#self.gameUI + 1] = command end
    base.sound = {
        Play = function() end,
        PlayFile = function(_, _, callback) if callback then callback(nil, 0, "simulator") end end,
        PlayURL = function(_, _, callback) if callback then callback(nil, 0, "simulator") end end,
    }
    base.jit = setmetatable({ arch = world.arch or "x64", os = "Linux" }, { __index = jit })
    base.system = { IsWindows = function() return false end, IsLinux = function() return true end, IsOSX = function() return false end }
    local function sortedPairs(t, keys)
        local i = 0
        return function()
            i = i + 1
            local key = keys[i]
            if key ~= nil then return key, t[key] end
        end
    end
    base.SortedPairs = function(t, desc)
        local keys = {}
        for k in pairs(t) do keys[#keys + 1] = k end
        table.sort(keys, function(a, b)
            if desc then return tostring(a) > tostring(b) end
            return tostring(a) < tostring(b)
        end)
        return sortedPairs(t, keys)
    end
    base.SortedPairsByValue = function(t, desc)
        local keys = {}
        for k in pairs(t) do keys[#keys + 1] = k end
        table.sort(keys, function(a, b)
            if desc then return t[a] > t[b] end
            return t[a] < t[b]
        end)
        return sortedPairs(t, keys)
    end
    base.CurTime = function() return world.time end
    base.SysTime = function() return world.time end
    base.RealTime = function() return world.time end
    base.FrameTime = function() return 0.015 end
    base.MsgC = function(...) self:log(concat(...)) end
    base.Msg = base.MsgC
    base.MsgN = base.MsgC
    base.print = function(...)
        local parts = {}
        for i = 1, select("#", ...) do parts[i] = tostring(select(i, ...)) end
        self:log(table.concat(parts, "\t"))
    end
    base.ErrorNoHalt = function(...) world:error(self.name, concat(...)) end
    base.NOTIFY_GENERIC, base.NOTIFY_ERROR, base.NOTIFY_UNDO, base.NOTIFY_HINT, base.NOTIFY_CLEANUP = 0, 1, 2, 3, 4
    base.HUD_PRINTNOTIFY, base.HUD_PRINTCONSOLE, base.HUD_PRINTTALK, base.HUD_PRINTCENTER = 1, 2, 3, 4
    base.util = {
        TableToJSON = function(t) return json.encode(t) end,
        JSONToTable = function(s)
            local ok, v = pcall(json.decode, s)
            if ok and type(v) == "table" then return v end
        end,
        AddNetworkString = function(name)
            assert(self.server, "util.AddNetworkString is server-side")
            world.pool[name] = true
            return 1
        end,
        NetworkStringToID = function(name) return world.pool[name] and 1 or 0 end,
        Compress = compress,
        Decompress = decompress,
        CRC = function(s) return tostring(crc32(s)) end,
        SHA256 = function(s) return string.rep(string.format("%08x", crc32(tostring(s))), 8) end,
        IsBinaryModuleInstalled = function() return false end,
        SteamIDTo64 = function(sid)
            local y, z = sid:match("^STEAM_%d:([01]):(%d+)$")
            if not y then return "0" end
            return "7656119" .. string.format("%010d", 7960265728 + tonumber(z) * 2 + tonumber(y))
        end,
    }
    base.game = {
        SinglePlayer = function() return false end,
        IsDedicated = function() return true end,
        GetMap = function() return "gm_construct" end,
        MaxPlayers = function() return world.maxPlayers or 128 end,
        GetIPAddress = function() return world.address or "loopback" end,
    }
    base.engine = { GetAddons = function() return {} end }
    base.team = {
        GetColor = function() return base.Color(255, 255, 100, 255) end,
        GetName = function(id) return id == 1001 and "Unassigned" or "Team " .. tostring(id) end,
    }
end

function Realm:installHook(base)
    local hooks = self.hooks
    local hook = {}
    function hook.Add(name, id, fn) hooks[name] = hooks[name] or {} hooks[name][id] = fn end
    function hook.Remove(name, id) if hooks[name] then hooks[name][id] = nil end end
    function hook.GetTable() return hooks end
    function hook.Call(name, gm, ...)
        local list = hooks[name]
        if list then
            local ids = {}
            for id in pairs(list) do ids[#ids + 1] = id end
            table.sort(ids, function(a, b) return tostring(a) < tostring(b) end)
            for _, id in ipairs(ids) do
                local fn = list[id]
                if fn then
                    local a, b, c, d
                    if type(id) == "string" then
                        a, b, c, d = fn(...)
                    elseif isValid(id) then
                        a, b, c, d = fn(id, ...)
                    else
                        list[id] = nil
                    end
                    if a ~= nil then return a, b, c, d end
                end
            end
        end
        if gm and gm[name] then return gm[name](gm, ...) end
    end
    function hook.Run(name, ...) return hook.Call(name, nil, ...) end
    base.hook = hook
end

function Realm:installTimer(base)
    local world, timers = self.world, self.timers
    local timer = {}
    function timer.Create(id, delay, reps, fn)
        timers[id] = { delay = math.max(delay, 0.001), reps = reps, fn = fn, nextRun = world.time + math.max(delay, 0.001), count = 0 }
    end
    function timer.Remove(id) timers[id] = nil end
    function timer.Exists(id) return timers[id] ~= nil end
    function timer.Simple(delay, fn)
        self.simple[#self.simple + 1] = { at = world.time + math.max(delay, 0.001), fn = fn }
    end
    base.timer = timer
end

function Realm:nextDue()
    local due
    for _, t in pairs(self.timers) do
        if not due or t.nextRun < due then due = t.nextRun end
    end
    for _, s in ipairs(self.simple) do
        if not due or s.at < due then due = s.at end
    end
    return due
end

function Realm:runTimers(now)
    local ids = {}
    for id in pairs(self.timers) do ids[#ids + 1] = id end
    table.sort(ids, function(a, b) return tostring(a) < tostring(b) end)
    for _, id in ipairs(ids) do
        local t = self.timers[id]
        if t and t.nextRun <= now then
            t.count = t.count + 1
            if t.reps > 0 and t.count >= t.reps then
                self.timers[id] = nil
            else
                t.nextRun = now + t.delay
            end
            self:protect(t.fn)
        end
    end
    local pending = self.simple
    self.simple = {}
    for _, s in ipairs(pending) do
        if s.at <= now then self:protect(s.fn) else self.simple[#self.simple + 1] = s end
    end
end

function Realm:protect(fn, ...)
    local ok, err = xpcall(fn, debug.traceback, ...)
    if not ok then self.world:error(self.name, err) end
    return ok, err
end

function Realm:installNet(base)
    local world = self.world
    local out, reader
    local net = {}
    local function need() assert(out, "net.Write* called without net.Start") return out end
    local function from() return reader or Bits.reader(Bits.writer()) end

    function net.Start(name)
        assert(world.pool[name], "Calling net.Start with unpooled message name: " .. name)
        out = { name = name, w = Bits.writer() }
    end
    function net.WriteUInt(v, bits) Bits.write(need().w, v, bits) end
    function net.ReadUInt(bits) return Bits.read(from(), bits) end
    function net.WriteInt(v, bits)
        if v < 0 then v = v + 2 ^ bits end
        Bits.write(need().w, v, bits)
    end
    function net.ReadInt(bits)
        local v = Bits.read(from(), bits)
        if v >= 2 ^ (bits - 1) then v = v - 2 ^ bits end
        return v
    end
    function net.WriteBool(v) Bits.write(need().w, v and 1 or 0, 1) end
    function net.ReadBool() return Bits.read(from(), 1) == 1 end
    function net.WriteFloat(v) Bits.write(need().w, Bits.floatToWord(v), 32) end
    function net.ReadFloat() return Bits.wordToFloat(Bits.read(from(), 32)) end
    world.doubles = world.doubles or {}
    local doubles = world.doubles
    function net.WriteDouble(v)
        doubles[#doubles + 1] = v
        Bits.write(need().w, #doubles, 32)
        Bits.write(need().w, 0, 32)
    end
    function net.ReadDouble()
        local id = Bits.read(from(), 32)
        Bits.read(from(), 32)
        return doubles[id] or 0
    end
    function net.WriteVector(v) net.WriteFloat(v.x) net.WriteFloat(v.y) net.WriteFloat(v.z) end
    function net.ReadVector() return M3.Vector(net.ReadFloat(), net.ReadFloat(), net.ReadFloat()) end
    function net.WriteAngle(a) net.WriteFloat(a.p) net.WriteFloat(a.y) net.WriteFloat(a.r) end
    function net.ReadAngle() return M3.Angle(net.ReadFloat(), net.ReadFloat(), net.ReadFloat()) end
    function net.WriteString(s)
        local w = need().w
        for i = 1, #s do
            local byte = s:byte(i)
            if byte == 0 then break end
            Bits.write(w, byte, 8)
        end
        Bits.write(w, 0, 8)
    end
    function net.ReadString()
        local r, chars = from(), {}
        while Bits.left(r) >= 8 do
            local byte = Bits.read(r, 8)
            if byte == 0 then break end
            chars[#chars + 1] = string.char(byte)
        end
        return table.concat(chars)
    end
    function net.WriteData(s, len)
        local w = need().w
        for i = 1, len or #s do Bits.write(w, s:byte(i) or 0, 8) end
    end
    function net.ReadData(len)
        local r, chars = from(), {}
        for i = 1, len do chars[i] = string.char(Bits.read(r, 8)) end
        return table.concat(chars)
    end
    function net.WriteEntity(e) Bits.write(need().w, isValid(e) and e:EntIndex() or 0, 13) end
    function net.ReadEntity() return world:Entity(Bits.read(from(), 13)) end
    function net.Receive(name, fn) self.receivers[name] = fn end

    local function finish(targets)
        local msg = need()
        out = nil
        assert(msg.w.n <= 65533 * 8, "net message too large: " .. msg.name)
        world.bytes[msg.name] = (world.bytes[msg.name] or 0) + math.ceil(msg.w.n / 8) * #targets
        for _, target in ipairs(targets) do
            world:Queue({ to = target, name = msg.name, w = msg.w, from = self.owner })
        end
    end

    local function recipients(target)
        if target == nil then return {} end
        if type(target) == "table" and getmetatable(target) == nil then return target end
        return { target }
    end

    if self.server then
        function net.Send(target)
            local list = {}
            for _, ply in ipairs(recipients(target)) do
                if world.clients[ply] then list[#list + 1] = world.clients[ply] end
            end
            finish(list)
        end
        function net.Broadcast()
            local list = {}
            for _, ply in ipairs(world.players) do
                if world.clients[ply] then list[#list + 1] = world.clients[ply] end
            end
            finish(list)
        end
    else
        function net.SendToServer() finish({ world.server }) end
    end

    function self.deliver(msg)
        local fn = self.receivers[msg.name]
        if not fn then
            self:log("net: no receiver for " .. msg.name)
            return
        end
        reader = Bits.reader(msg.w)
        if self.server then self:protect(fn, msg.w.n, msg.from) else self:protect(fn, msg.w.n) end
        reader = nil
    end

    base.net = net
end

local function newConVar(name, default, store, help, callbacks)
    local cv = {}
    function cv:GetName() return name end
    function cv:GetDefault() return default end
    function cv:GetHelpText() return help or "" end
    function cv:GetString() return tostring(store[name]) end
    function cv:GetInt() return math.floor(tonumber(store[name]) or 0) end
    function cv:GetFloat() return tonumber(store[name]) or 0 end
    function cv:GetBool() return (tonumber(store[name]) or 0) ~= 0 end
    function cv:SetString(v)
        local old = store[name]
        store[name] = tostring(v)
        for _, fn in pairs(callbacks[name] or {}) do fn(name, old, store[name]) end
    end
    function cv:SetInt(v) cv:SetString(tostring(math.floor(v))) end
    function cv:SetFloat(v) cv:SetString(tostring(v)) end
    function cv:SetBool(v) cv:SetString(v and "1" or "0") end
    return cv
end

function Realm:installConVars(base)
    local objects, values = {}, {}
    function base.CreateConVar(name, default, _, help)
        if objects[name] then return objects[name] end
        if values[name] == nil then values[name] = tostring(default) end
        objects[name] = newConVar(name, tostring(default), values, help, self.cvarCallbacks)
        return objects[name]
    end
    function base.CreateClientConVar(name, default, _, _, help)
        assert(not self.server, "CreateClientConVar is client-side")
        return base.CreateConVar(name, default, 0, help)
    end
    function base.GetConVar(name) return objects[name] end
    function base.RunConsoleCommand(name, ...)
        local parts = { ... }
        if objects[name] then
            objects[name]:SetString(parts[1] or "")
            return
        end
        self:RunCommand(self.server and NULL or self.owner, name .. " " .. table.concat(parts, " "))
    end
    base.cvars = {
        AddChangeCallback = function(name, fn, id)
            self.cvarCallbacks[name] = self.cvarCallbacks[name] or {}
            self.cvarCallbacks[name][id or fn] = fn
        end,
        RemoveChangeCallback = function(name, id)
            if self.cvarCallbacks[name] then self.cvarCallbacks[name][id] = nil end
        end,
    }
    base.concommand = {
        Add = function(name, fn, autocomplete) self.commands[string.lower(name)] = { fn = fn, autocomplete = autocomplete } end,
        Remove = function(name) self.commands[string.lower(name)] = nil end,
    }
end

function Realm:RunCommand(ply, line)
    local name, rest = line:match("^%s*(%S+)%s*(.-)%s*$")
    local cmd = name and self.commands[string.lower(name)]
    if not cmd then return false end
    local args, i = {}, 1
    while i <= #rest do
        local c = rest:sub(i, i)
        if c:match("%s") then
            i = i + 1
        elseif c == '"' then
            local close = rest:find('"', i + 1, true) or #rest + 1
            args[#args + 1] = rest:sub(i + 1, close - 1)
            i = close + 1
        elseif c:match("[{}()':]") then
            args[#args + 1] = c
            i = i + 1
        else
            local stop = rest:find("[%s\"{}()':]", i) or #rest + 1
            args[#args + 1] = rest:sub(i, stop - 1)
            i = stop
        end
    end
    self:protect(cmd.fn, ply or NULL, name, args, rest)
    return true
end

function Realm:visible(path)
    if self.server then return true end
    return self.world.sent[path] == true
end

function Realm:resolve(path)
    for _, root in ipairs(self.world.roots) do
        if fs.exists(root .. path) then return root .. path end
    end
end

function Realm:installFiles(base)
    local world = self.world
    local file = {}

    function file.Find(pattern, where)
        if where == "DATA" then
            local files = {}
            local matcher = fs.glob(pattern)
            for path in pairs(self.data) do
                if path:match(matcher) then files[#files + 1] = basename(path) end
            end
            table.sort(files)
            return files, {}
        end
        if where ~= "LUA" then return {}, {} end
        local dir, mask = dirname(pattern), fs.glob(basename(pattern))
        local seen, files = {}, {}
        for _, root in ipairs(world.roots) do
            local f = fs.list(root .. dir)
            for _, name in ipairs(f) do
                if name:match(mask) and not seen[name] and self:visible(dir .. name) then
                    seen[name] = true
                    files[#files + 1] = name
                end
            end
        end
        table.sort(files)
        return files, {}
    end

    function file.Exists(path, where)
        if where == "DATA" then return self.data[path] ~= nil end
        if where == "GAME" then return world.contentMounted and fs.exists(world.contentRoot .. path) end
        if where == "LUA" then return self:resolve(path) ~= nil and self:visible(path) end
        return false
    end

    function file.Read(path, where)
        if where == "DATA" then return self.data[path] end
        local full = self:resolve(path)
        return full and fs.read(full)
    end

    function file.Write(path, content) self.data[path] = content end
    function file.Append(path, content) self.data[path] = (self.data[path] or "") .. content end
    function file.Delete(path) self.data[path] = nil end
    function file.Rename(from, to)
        if self.data[from] == nil or self.data[to] ~= nil then return false end
        self.data[to], self.data[from] = self.data[from], nil
        return true
    end
    function file.CreateDir() end
    base.file = file

    function base.include(path)
        local full = self:resolve(path)
        if not full or not self:visible(path) then error("Couldn't include file '" .. path .. "' (File not found)", 2) end
        local results = { pcall(self.runFile, self, full, path) }
        if not results[1] then
            world:error(self.name, "[include] " .. tostring(results[2]))
            return
        end
        return unpack(results, 2, table.maxn(results))
    end

    function base.CompileFile(path)
        local full = self:resolve(path)
        if not full or not self:visible(path) then return nil end
        local chunk, err = loadfile(full)
        if not chunk then
            world:error(self.name, "[CompileFile] " .. tostring(err))
            return nil
        end
        return function(...) return self:runFile(full, path) end
    end

    function base.AddCSLuaFile(path)
        assert(self.server, "AddCSLuaFile is server-side")
        path = path or self.stack[#self.stack]
        if not self:resolve(path) then error("AddCSLuaFile: couldn't find '" .. tostring(path) .. "'", 2) end
        world.sent[path] = true
    end
end

function Realm:runFile(full, logical)
    local chunk, err = loadfile(full)
    if not chunk then error(err, 0) end
    setfenv(chunk, self.env)
    self.stack[#self.stack + 1] = logical or full
    local results = { pcall(chunk) }
    self.stack[#self.stack] = nil
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2, table.maxn(results))
end

function Realm:installPlayers(base)
    local world = self.world
    local function list()
        local out = {}
        for i, p in ipairs(world.players) do out[i] = p end
        return out
    end
    base.player = {
        GetAll = list,
        GetHumans = function()
            local out = {}
            for _, p in ipairs(world.players) do if not p.bot then out[#out + 1] = p end end
            return out
        end,
        GetBots = function()
            local out = {}
            for _, p in ipairs(world.players) do if p.bot then out[#out + 1] = p end end
            return out
        end,
        Iterator = function() return ipairs(list()) end,
        GetCount = function() return #world.players end,
        GetBySteamID64 = function(sid)
            for _, p in ipairs(world.players) do if p:SteamID64() == sid then return p end end
            return false
        end,
        GetBySteamID = function(sid)
            for _, p in ipairs(world.players) do if p:SteamID() == sid then return p end end
            return false
        end,
    }
    base.Player = function(userid)
        for _, p in ipairs(world.players) do if p.userid == userid then return p end end
        return NULL
    end
    base.Entity = function(index) return world:Entity(index) end
end

local function overlap(aMin, aMax, bMin, bMax)
    return aMin.x < bMax.x and aMax.x > bMin.x and aMin.y < bMax.y and aMax.y > bMin.y and aMin.z < bMax.z and aMax.z > bMin.z
end

local function filtered(filter, ent)
    if filter == nil then return false end
    if type(filter) == "table" and getmetatable(filter) == nil then
        for _, f in ipairs(filter) do if f == ent then return true end end
        return false
    end
    return filter == ent
end

function Realm:installWorld(base)
    local world = self.world
    local V = M3.Vector
    local FakeEntity = require("mocks.entities")
    base.MASK_SOLID, base.MASK_PLAYERSOLID, base.MASK_VISIBLE, base.MASK_SHOT = 33570827, 33636363, 24705, 1174421507
    base.MASK_OPAQUE, base.MASK_SOLID_BRUSHONLY, base.CONTENTS_SOLID, base.CONTENTS_MOVEABLE = 16513, 16395, 1, 16384
    base.MOVETYPE_NONE, base.MOVETYPE_WALK, base.MOVETYPE_NOCLIP = 0, 2, 8
    base.RENDERGROUP_OPAQUE, base.RENDERGROUP_TRANSLUCENT, base.RENDERMODE_NORMAL, base.RENDERMODE_TRANSCOLOR = 6, 7, 0, 4
    base.vector_origin, base.angle_zero = V(0, 0, 0), M3.Angle(0, 0, 0)
    base.KEY_G, base.KEY_H, base.KEY_E = 17, 18, 15
    base.IsFirstTimePredicted = function() return true end
    base.VectorRand = function() return V(0, 0, 1) end

    base.util.TraceLine = function(t)
        local s, e = t.start, t.endpos
        local result = { Hit = false, HitPos = V(e.x, e.y, e.z), Fraction = 1, StartSolid = s.z < 0, HitNormal = V(0, 0, 1), Entity = NULL }
        if s.z >= 0 and e.z < 0 then
            local f = s.z / (s.z - e.z)
            result.Hit, result.Fraction = true, f
            result.HitPos = V(s.x + (e.x - s.x) * f, s.y + (e.y - s.y) * f, 0)
        end
        for _, solid in ipairs(world.solids) do
            local mid = V((s.x + e.x) / 2, (s.y + e.y) / 2, (s.z + e.z) / 2)
            if overlap(mid, mid, solid[1], solid[2]) then
                result.Hit, result.Fraction, result.HitPos = true, 0.5, mid
            end
        end
        return result
    end

    base.util.TraceHull = function(t)
        local pos = t.endpos
        local mins, maxs = pos + t.mins, pos + t.maxs
        if mins.z < 0 then return { Hit = true, StartSolid = true, HitPos = pos, Entity = NULL } end
        for _, solid in ipairs(world.solids) do
            if overlap(mins, maxs, solid[1], solid[2]) then return { Hit = true, StartSolid = true, HitPos = pos, Entity = NULL } end
        end
        for _, ply in ipairs(world.players) do
            if not filtered(t.filter, ply) and overlap(mins, maxs, ply.pos + V(-16, -16, 0), ply.pos + V(16, 16, 72)) then
                return { Hit = true, StartSolid = true, HitPos = pos, Entity = ply }
            end
        end
        return { Hit = false, StartSolid = false, HitPos = pos, Entity = NULL }
    end

    base.ents = {
        Create = function(class)
            assert(self.server, "ents.Create is server-side")
            local ent = FakeEntity.new(world, class)
            local index = 200
            while world.entities[index] do index = index + 1 end
            ent.index = index
            world.entities[index] = ent
            return ent
        end,
        GetAll = function()
            local out = {}
            for _, p in ipairs(world.players) do out[#out + 1] = p end
            for _, e in pairs(world.entities) do out[#out + 1] = e end
            return out
        end,
        FindInBox = function(mins, maxs)
            local out = {}
            for _, e in pairs(world.entities) do
                if overlap(e.pos, e.pos, mins, maxs) then out[#out + 1] = e end
            end
            return out
        end,
    }
end

function Realm:installServer(base)
    local world = self.world
    world.http = world.http or { requests = {} }
    base.HTTP = function(req)
        world.http.requests[#world.http.requests + 1] = req
        local respond = world.http.responder
        if respond then
            base.timer.Simple(0.05, function()
                local code, body, failure = respond(req)
                if failure then req.failed(failure) else req.success(code or 200, body or "", {}) end
            end)
        end
        return true
    end
    base.sql = {
        QueryTyped = function() return {} end,
        Query = function() return {} end,
        LastError = function() return nil end,
        TableExists = function(name) return world.sqlTables ~= nil and world.sqlTables[name] == true end,
        SQLStr = function(s) return "'" .. tostring(s):gsub("'", "''") .. "'" end,
    }
    base.resource = {
        AddWorkshop = function(id) world.resources[#world.resources + 1] = "workshop:" .. tostring(id) end,
        AddFile = function(path) world.resources[#world.resources + 1] = "file:" .. path end,
    }
end

function Realm:installClient(base)
    local owner = self.owner
    self.fonts, self.legacy = {}, {}
    require("mocks.client_ui")(self, base)
    base.LocalPlayer = function() return owner end
    base.chat = { AddText = function(...) self:log("chat: " .. concat(...)) end, PlaySound = function() end }
    base.notification = { AddLegacy = function(text, kind) self.notices[#self.notices + 1] = { text = text, kind = kind } end, AddProgress = function() end, Kill = function() end }
    base.CreateConVar("gmod_language", self.world.clientLanguage[owner] or "en", 0)
end

return Realm
