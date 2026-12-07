local Realm = require("mocks.realm")
local FakePlayer = require("mocks.player")

local World = {}
World.__index = World

function World.Prefix()
    return PLIB_TEST and PLIB_TEST.prefix or ""
end

-- p_lib and the Lab, or p_lib and the addons given with --addon.
function World.DefaultRoots()
    local prefix = World.Prefix()
    local addons = PLIB_TEST and PLIB_TEST.addons or {}
    if #addons == 0 then return { prefix .. "p_lib/lua/", prefix .. "p_lib_lab/lua/" } end
    local roots = { prefix .. "p_lib/lua/" }
    for _, addon in ipairs(addons) do roots[#roots + 1] = addon .. "lua/" end
    return roots
end

local AUTORUN = "autorun/p_lib_init.lua"

function World.new(opts)
    opts = opts or {}
    local self = setmetatable({
        time = 0,
        roots = opts.roots or World.DefaultRoots(),
        pool = {},
        sent = {},
        queue = {},
        players = {},
        entities = {},
        clients = {},
        clientLanguage = {},
        groups = { user = "user", admin = "user", superadmin = "admin" },
        resources = {},
        bytes = {},
        solids = {},
        screen = opts.screen or { 1920, 1080 },
        contentMounted = opts.content ~= false,
        contentRoot = World.Prefix() .. "p_lib/",
        logs = {},
        errors = {},
        verbose = os.getenv("PLIB_VERBOSE") ~= nil,
        nextUserId = 1,
    }, World)
    self.server = Realm.new(self, true)
    self.server.data["p_lib/database.json"] = '{"driver":"memory"}'
    for path, content in pairs(opts.data or {}) do self.server.data[path] = content end
    return self
end

function World:log(realm, text)
    self.logs[#self.logs + 1] = { realm = realm, text = text }
    if self.verbose then io.write("    [" .. realm .. "] " .. text .. "\n") end
end

function World:error(realm, text)
    self.errors[#self.errors + 1] = { realm = realm, text = text }
    if self.verbose then io.write("    [" .. realm .. "] ERROR " .. text .. "\n") end
end

function World:LogContains(needle, realm)
    for _, entry in ipairs(self.logs) do
        if (not realm or entry.realm == realm) and entry.text:find(needle, 1, true) then return true end
    end
    return false
end

function World:Errors()
    local out = {}
    for _, e in ipairs(self.errors) do out[#out + 1] = e.realm .. ": " .. e.text end
    for _, e in ipairs(self.logs) do
        if (e.text:find("failed:", 1, true) or e.text:find("failed to load", 1, true)) and e.text:find("^%[") then out[#out + 1] = e.realm .. ": " .. e.text end
    end
    return out
end

function World:GroupRoot(name)
    local seen = {}
    while name and not seen[name] do
        if name == "user" or name == "admin" or name == "superadmin" then return name end
        seen[name] = true
        name = self.groups[name]
    end
    return "user"
end

function World:Entity(index)
    for _, p in ipairs(self.players) do
        if p.index == index then return p end
    end
    return self.entities[index] or self.server.base.NULL
end

function World:Boot()
    self.sent[AUTORUN] = true
    self.server.env.include(AUTORUN)
    self.server.env.hook.Run("Initialize")
    self.server.env.hook.Run("InitPostEntity")
    self:Pump()
    return self.server.env.PLib
end

local function freeIndex(players)
    local used = {}
    for _, p in ipairs(players) do used[p.index] = true end
    local i = 1
    while used[i] do i = i + 1 end
    return i
end

function World:AddPlayer(opts)
    opts = opts or {}
    local id = self.nextUserId
    self.nextUserId = id + 1
    opts.steamid64 = opts.steamid64 or ("7656119" .. string.format("%010d", 8000000000 + id))
    opts.name = opts.name or ("Player" .. id)
    local ply = FakePlayer.new(self, opts)
    ply.userid = id
    ply.index = freeIndex(self.players)
    self.players[#self.players + 1] = ply
    self.clientLanguage[ply] = opts.language
    self.server.env.hook.Run("PlayerInitialSpawn", ply, false)
    if opts.connect ~= false and not opts.bot then self:Connect(ply) end
    self:Pump()
    return ply
end

function World:Connect(ply)
    local client = Realm.new(self, false, ply)
    self.clients[ply] = client
    local ok, err = pcall(client.env.include, AUTORUN)
    if not ok then self:error(client.name, err) end
    client.env.hook.Run("Initialize")
    client.env.hook.Run("InitPostEntity")
    self:Pump()
    return client
end

function World:Client(ply)
    return self.clients[ply]
end

function World:RemovePlayer(ply)
    for i, p in ipairs(self.players) do
        if p == ply then
            table.remove(self.players, i)
            break
        end
    end
    self.server.env.hook.Run("PlayerDisconnected", ply)
    ply.valid = false
    self.clients[ply] = nil
end

function World:Queue(msg)
    self.queue[#self.queue + 1] = msg
end

function World:Pump()
    local guard = 0
    while #self.queue > 0 do
        guard = guard + 1
        assert(guard < 100000, "network loop")
        local msg = table.remove(self.queue, 1)
        if msg.to == self.server or self.clients[msg.to.owner] == msg.to then
            msg.to.received[#msg.to.received + 1] = msg.name
            msg.to.deliver(msg)
        end
    end
end

function World:Advance(seconds)
    local target = self.time + seconds
    local guard = 0
    while true do
        guard = guard + 1
        assert(guard < 200000, "timer loop")
        local due = self.server:nextDue()
        local thinking = self.server.hooks.Think and next(self.server.hooks.Think) ~= nil
        for _, client in pairs(self.clients) do
            local d = client:nextDue()
            if d and (not due or d < due) then due = d end
            if client.hooks.Think and next(client.hooks.Think) ~= nil then thinking = true end
        end
        if thinking then
            local frame = self.time + 0.05
            if not due or frame < due then due = frame end
        end
        if not due or due > target then break end
        if due > self.time then self.time = due end
        self.server:runTimers(self.time)
        for _, client in pairs(self.clients) do client:runTimers(self.time) end
        if thinking then
            self.server:protect(self.server.env.hook.Run, "Think")
            for _, client in pairs(self.clients) do client:protect(client.env.hook.Run, "Think") end
        end
        self:Pump()
    end
    self.time = target
    self:Pump()
end

function World:Say(ply, text)
    local result = self.server.env.hook.Run("PlayerSay", ply, text, false)
    self:Pump()
    if result == nil then return text end
    return result
end

function World:ServerCommand(line)
    local ok = self.server:RunCommand(nil, line)
    self:Pump()
    return ok
end

function World:ClientCommand(ply, line)
    local ok = self.clients[ply]:RunCommand(ply, line)
    self:Pump()
    return ok
end

function World:Received(ply, name)
    local count = 0
    for _, received in ipairs(self.clients[ply].received) do
        if received == name then count = count + 1 end
    end
    return count
end

return World
