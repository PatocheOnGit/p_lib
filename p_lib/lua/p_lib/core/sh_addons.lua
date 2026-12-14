local Addons = { list = {}, byId = {}, manifests = {}, problems = {}, extensions = {} }
PLib.Addons = Addons

local Util, Version, I18n, Config, Prefs, Perm, Net, Commands = PLib.Util, PLib.Version, PLib.I18n, PLib.Config, PLib.Prefs, PLib.Perm, PLib.Net, PLib.Commands

local ID_PATTERN = "^[%a][%w_]*$"
local ROOT_PATTERN = "^[%w_/]+/$"
local MANIFEST_DIR = "p_lib_addons/"

Addons.MANIFEST_DIR = MANIFEST_DIR

local function problem(id, text)
    Addons.problems[#Addons.problems + 1] = { id = id, text = text }
    PLib.Log.Error("%s: %s", tostring(id), text)
end

Addons.Problem = problem

local function isStringList(t, pattern)
    if t == nil then return true end
    if not Util.IsList(t) then return false end
    for _, v in ipairs(t) do
        if type(v) ~= "string" or (pattern and not string.find(v, pattern)) then return false end
    end
    return true
end

function Addons.Validate(m, known)
    if type(m) ~= "table" then return false, "manifest must return a table" end
    if type(m.id) ~= "string" or not string.find(m.id, ID_PATTERN) or #m.id > 32 then return false, "invalid id" end
    if m.id == "p_lib" then return false, "id p_lib is reserved" end
    m.prefix = m.prefix or m.id
    if type(m.prefix) ~= "string" or not string.find(m.prefix, ID_PATTERN) or #m.prefix > 16 then return false, "invalid prefix" end
    if not Version.Parse(m.version) then return false, "invalid version (expected x.y.z)" end
    if m.name ~= nil and (type(m.name) ~= "string" or #m.name > 64) then return false, "invalid name" end
    if m.command ~= nil and (type(m.command) ~= "string" or not string.find(m.command, ID_PATTERN) or #m.command > 32) then return false, "invalid command" end
    if type(m.root) ~= "string" or not string.find(m.root, ROOT_PATTERN) then return false, "invalid root (expected folder/)" end
    if m.requires ~= nil and type(m.requires) ~= "table" then return false, "requires must be a table" end
    for dep, range in pairs(m.requires or {}) do
        if type(dep) ~= "string" or type(range) ~= "string" then return false, "invalid requires entry" end
    end
    if not isStringList(m.after, "^[%a][%w_]*%??$") then return false, "after must be a list of addon ids" end
    if not isStringList(m.uses) then return false, "uses must be a list of module names" end
    for _, name in ipairs(m.uses or {}) do
        if not known[name] then return false, "unknown p_lib module " .. name .. " (p_lib " .. PLib.VERSION .. ")" end
    end
    if not isStringList(m.content, "^%w+$") then return false, "content must be a list of Workshop ids or \"self\"" end
    for _, item in ipairs(m.content or {}) do
        if item ~= "self" and not string.find(item, "^%d+$") then return false, "content must be a list of Workshop ids or \"self\"" end
    end
    if not isStringList(m.files) then return false, "files must be a list" end
    if not isStringList(m.dropins, "^[%w_/]+/$") then return false, "dropins must be a list of folders" end
    return true
end

function Addons.Discover(known)
    local found = file.Find(MANIFEST_DIR .. "*.lua", "LUA")
    table.sort(found)
    for _, name in ipairs(found) do
        local path = MANIFEST_DIR .. name
        if SERVER then AddCSLuaFile(path) end
        local ok, manifest = pcall(PLib.Loader.Run, path)
        if not ok then
            problem(name, "manifest failed to load: " .. tostring(manifest))
        else
            local valid, err = Addons.Validate(manifest, known)
            if not valid then
                problem(name, "invalid manifest: " .. err)
            elseif Addons.manifests[manifest.id] then
                problem(manifest.id, "declared twice (" .. name .. ")")
            else
                Addons.manifests[manifest.id] = manifest
            end
        end
    end
end

function Addons.Uses()
    local set = {}
    for _, m in pairs(Addons.manifests) do
        for _, name in ipairs(m.uses or {}) do set[name] = true end
    end
    return set
end

function Addons.Order()
    local order, state, bad = {}, {}, {}
    local ids = Util.SortedKeys(Addons.manifests)
    local function visit(id, chain)
        if bad[id] then return false, "depends on " .. id .. " which cannot load" end
        if state[id] == "done" then return true end
        if state[id] == "visiting" then return false, "dependency cycle: " .. table.concat(chain, " -> ") .. " -> " .. id end
        state[id] = "visiting"
        local m = Addons.manifests[id]
        local hard, soft = {}, {}
        for dep in pairs(m.requires or {}) do
            if dep ~= "p_lib" and Addons.manifests[dep] then hard[#hard + 1] = dep end
        end
        for _, entry in ipairs(m.after or {}) do
            local dep = string.gsub(entry, "%?$", "")
            if Addons.manifests[dep] and dep ~= id then soft[#soft + 1] = dep end
        end
        table.sort(hard)
        table.sort(soft)
        chain[#chain + 1] = id
        for _, dep in ipairs(hard) do
            local ok, err = visit(dep, chain)
            if not ok then
                chain[#chain] = nil
                state[id] = nil
                return false, err
            end
        end
        for _, dep in ipairs(soft) do
            if state[dep] ~= "visiting" then visit(dep, chain) end
        end
        chain[#chain] = nil
        state[id] = "done"
        order[#order + 1] = id
        return true
    end
    for _, id in ipairs(ids) do
        if state[id] ~= "done" and not bad[id] then
            local ok, err = visit(id, {})
            if not ok then
                bad[id] = true
                problem(id, err)
                for key, value in pairs(state) do
                    if value == "visiting" then state[key] = nil end
                end
            end
        end
    end
    return order, bad
end

local function prefixed(prefix, name)
    return prefix .. "." .. name
end

local function privilegeName(id, value)
    if value == nil then return nil end
    if string.sub(value, 1, 1) == "@" then return string.sub(value, 2) end
    return id .. "." .. value
end

local function withPrivilege(id, def)
    if def.privilege == nil then return def end
    local copy = {}
    for k, v in pairs(def) do copy[k] = v end
    copy.privilege = privilegeName(id, def.privilege)
    return copy
end

function Addons.Context(m)
    local id, prefix = m.id, m.prefix
    local A = { id = id, prefix = prefix, version = m.version, manifest = m, name = m.name or id, root = m.root }
    A.Log = PLib.Logger(A.name)

    function A.L(key, args, code) return I18n.T(id, key, args, code) end
    function A.Phrases(code, phrases) I18n.Add(code, phrases, id) end
    function A.Key(key) return id .. "." .. key end

    if SERVER then
        function A.Notify(recipients, key, args, kind) PLib.Notify(recipients, id, key, args, kind) end
    else
        function A.Notify(key, args, kind) PLib.Notify(id, key, args, kind) end
    end

    A.Config = {
        Define = function(key, def) return Config.Define(id .. "." .. key, def) end,
        Get = function(key) return Config.Get(id .. "." .. key) end,
        IsDefault = function(key) return Config.IsDefault(id .. "." .. key) end,
        Default = function(key) return Config.Default(id .. "." .. key) end,
        Override = function(key, value) return Config.Override(id .. "." .. key, value) end,
        OnChanged = function(key, owner, fn) return Config.OnChanged(id .. "." .. key, owner, fn) end,
        Set = function(key, value, actor) return Config.Set(id .. "." .. key, value, actor) end,
        Reset = function(key, actor) return Config.Reset(id .. "." .. key, actor) end,
        Keys = function() return Config.Keys(id) end,
    }

    A.Prefs = {
        Define = function(key, def) return Prefs.Define(prefix .. "_" .. key, def) end,
        Get = function(key) return Prefs.Get(prefix .. "_" .. key) end,
        Set = function(key, value) return Prefs.Set(prefix .. "_" .. key, value) end,
        OnChanged = function(key, owner, fn) return Prefs.OnChanged(prefix .. "_" .. key, owner, fn) end,
        Name = function(key) return prefix .. "_" .. key end,
    }

    A.Perm = {
        Register = function(name, minAccess, description) return Perm.Register(id .. "." .. name, minAccess, description) end,
        Has = function(ply, name) return Perm.Has(ply, id .. "." .. name) end,
        Name = function(name) return id .. "." .. name end,
    }

    A.Net = {
        Name = function(name) return prefixed(prefix, name) end,
        Register = function(name, def) return Net.Register(prefixed(prefix, name), withPrivilege(id, def)) end,
        Receive = function(name, fn) return Net.Receive(prefixed(prefix, name), fn) end,
        Send = function(name, data, recipients) return Net.Send(prefixed(prefix, name), data, recipients) end,
        SendToServer = function(name, data) return Net.SendToServer(prefixed(prefix, name), data) end,
        RegisterRequest = function(name, def) return Net.RegisterRequest(prefixed(prefix, name), withPrivilege(id, def)) end,
        Answer = function(name, fn) return Net.Answer(prefixed(prefix, name), fn) end,
        Request = function(name, data, cb, timeout) return Net.Request(prefixed(prefix, name), data, cb, timeout) end,
        RequestAsync = function(name, data, timeout) return Net.RequestAsync(prefixed(prefix, name), data, timeout) end,
        RegisterStream = function(name, def) return Net.RegisterStream(prefixed(prefix, name), withPrivilege(id, def)) end,
        ReceiveStream = function(name, fn) return Net.ReceiveStream(prefixed(prefix, name), fn) end,
        Stream = function(name, payload, recipients, onDone) return Net.Stream(prefixed(prefix, name), payload, recipients, onDone) end,
        StreamToServer = function(name, payload, onDone) return Net.StreamToServer(prefixed(prefix, name), payload, onDone) end,
    }

    local command = m.command or id
    A.Commands = {
        Add = function(sub, spec)
            Commands.Root(command, id)
            spec.privilege = privilegeName(id, spec.privilege)
            return Commands.Add(command, sub, spec)
        end,
        ChatAlias = function(word)
            Commands.Root(command, id)
            return Commands.ChatAlias(command, word)
        end,
        Name = command,
    }

    if SERVER then
        local Storage = PLib.Storage
        local function t(name) return prefix .. "_" .. name end
        A.Storage = {
            Table = t,
            Define = function(name, def) return Storage.Define(t(name), def) end,
            Insert = function(name, row, cb) return Storage.Insert(t(name), row, cb) end,
            Upsert = function(name, row, keys, cb) return Storage.Upsert(t(name), row, keys, cb) end,
            Select = function(name, query, cb) return Storage.Select(t(name), query, cb) end,
            First = function(name, where, cb) return Storage.First(t(name), where, cb) end,
            Count = function(name, where, cb) return Storage.Count(t(name), where, cb) end,
            Update = function(name, where, values, cb) return Storage.Update(t(name), where, values, cb) end,
            Delete = function(name, where, cb) return Storage.Delete(t(name), where, cb) end,
            Batch = Storage.Batch,
        }

        local hooks = 0
        function A.OnPlayerReady(fn)
            hooks = hooks + 1
            hook.Add("PLib.PlayerReady", "PLib." .. id .. "." .. hooks, fn)
        end
    end

    Perm.Register(id .. ".config", "superadmin", "Edit the " .. A.name .. " settings")
    for _, extend in ipairs(Addons.extensions) do
        local ok, err = xpcall(extend, debug.traceback, A, m)
        if not ok then PLib.Log.Error("context extension failed for %s: %s", id, tostring(err)) end
    end
    return A
end

function Addons.Extend(fn)
    Addons.extensions[#Addons.extensions + 1] = fn
end

function Addons.Get(id)
    local entry = Addons.byId[id]
    return entry and entry.ctx
end

PLib.Get = Addons.Get

local function dependencyProblem(m)
    local range = m.requires and m.requires.p_lib
    if range and not Version.Satisfies(PLib.VERSION, range) then
        return "requires p_lib " .. range .. " but " .. PLib.VERSION .. " is installed"
    end
    for dep, depRange in pairs(m.requires or {}) do
        if dep ~= "p_lib" then
            local entry = Addons.byId[dep]
            if not entry then return "requires " .. dep .. " which is not installed" end
            if entry.state ~= "loaded" then return "requires " .. dep .. " which failed to load" end
            if not Version.Satisfies(entry.manifest.version, depRange) then
                return "requires " .. dep .. " " .. depRange .. " but " .. entry.manifest.version .. " is installed"
            end
        end
    end
end

function Addons.LoadAll(loader)
    local order, bad = Addons.Order()
    for id in pairs(bad) do
        local entry = { id = id, manifest = Addons.manifests[id], state = "skipped", reason = "dependency problem", files = 0 }
        Addons.byId[id] = entry
        Addons.list[#Addons.list + 1] = entry
    end
    for _, id in ipairs(order) do
        local m = Addons.manifests[id]
        local entry = { id = id, manifest = m, state = "pending", files = 0 }
        Addons.byId[id] = entry
        Addons.list[#Addons.list + 1] = entry
        local reason = dependencyProblem(m)
        if reason then
            entry.state = "skipped"
            entry.reason = reason
            problem(id, reason)
        else
            local started = SysTime()
            local ok, err = pcall(function()
                entry.ctx = Addons.Context(m)
                loader.Lang(m.root .. "lang/", id)
                for _, item in ipairs(m.files or {}) do
                    for _, path in ipairs(loader.Expand(m.root, item)) do
                        loader.File(path)
                        entry.files = entry.files + 1
                    end
                end
                for _, folder in ipairs(m.dropins or {}) do
                    for _, path in ipairs(loader.Expand("", folder .. "*")) do
                        local okDrop, errDrop = pcall(loader.File, path)
                        if not okDrop then problem(id, "drop-in " .. path .. " failed: " .. tostring(errDrop)) end
                    end
                end
            end)
            entry.ms = (SysTime() - started) * 1000
            if ok then
                entry.state = "loaded"
                Util.RunHook("PLib.AddonLoaded", id, entry.ctx)
            else
                entry.state = "failed"
                entry.reason = tostring(err)
                problem(id, "failed to load: " .. tostring(err))
            end
        end
    end
end

function Addons.Status()
    local out = {}
    for _, entry in ipairs(Addons.list) do
        out[#out + 1] = { id = entry.id, version = entry.manifest.version, state = entry.state, reason = entry.reason, ms = entry.ms or 0, files = entry.files }
    end
    return out
end
