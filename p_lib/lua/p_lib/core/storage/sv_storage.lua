local Storage = { tables = {}, drivers = {}, waiting = {} }
PLib.Storage = Storage

local Log = PLib.Log

local NAME_PATTERN = "^[%a_][%w_]*$"
local TYPES = { integer = true, text = true, real = true }
local OPS = { ["="] = true, ["!="] = true, ["<"] = true, ["<="] = true, [">"] = true, [">="] = true, ["in"] = true, contains = true }
local MAX_IN = 500
local MAX_LIMIT = 1000
local SETTINGS_FILE = "p_lib/database.json"

Storage.MAX_LIMIT = MAX_LIMIT

local function normalizeColumn(spec)
    local column = { name = spec[1], type = spec[2] }
    assert(type(column.name) == "string" and string.find(column.name, NAME_PATTERN) and #column.name <= 64, "Storage: invalid column name")
    assert(TYPES[column.type], "Storage: invalid column type for " .. column.name)
    column.primary = spec.primary == true
    column.auto = spec.auto == true
    column.notNull = spec.notNull == true or column.primary
    column.default = spec.default
    column.size = spec.size
    column.long = spec.long == true
    if column.auto then assert(column.primary and column.type == "integer", "Storage: auto requires an integer primary key") end
    return column
end

function Storage.Define(name, def)
    assert(type(name) == "string" and string.find(name, NAME_PATTERN) and #name <= 64, "Storage.Define: invalid table name " .. tostring(name))
    local previous = Storage.tables[name]
    local tdef = { name = name, columns = {}, byName = {}, primary = {}, indexes = {}, unique = {}, shared = def.shared == true, waiting = previous and previous.waiting or {} }
    for i, spec in ipairs(def.columns) do
        local column = normalizeColumn(spec)
        assert(not tdef.byName[column.name], "Storage: duplicate column " .. column.name)
        tdef.columns[i] = column
        tdef.byName[column.name] = column
        if column.primary then tdef.primary[#tdef.primary + 1] = column.name end
    end
    assert(#tdef.primary > 0, "Storage: table " .. name .. " needs a primary key")
    for _, list in ipairs(def.indexes or {}) do
        for _, col in ipairs(list) do assert(tdef.byName[col], "Storage: unknown index column " .. col) end
        tdef.indexes[#tdef.indexes + 1] = list
    end
    for _, list in ipairs(def.unique or {}) do
        for _, col in ipairs(list) do assert(tdef.byName[col], "Storage: unknown unique column " .. col) end
        tdef.unique[#tdef.unique + 1] = list
    end
    Storage.tables[name] = tdef
    local driver = Storage.DriverFor(tdef)
    if driver and driver.ready then Storage.Prepare(driver, tdef) end
    return tdef
end

-- mysql creates/alters tables async, queries wait for their table
function Storage.Prepare(driver, tdef)
    tdef.createdOn = nil
    driver:CreateTable(tdef, function()
        if Storage.tables[tdef.name] ~= tdef then return end
        tdef.createdOn = driver
        local waiting = tdef.waiting
        tdef.waiting = {}
        for _, run in ipairs(waiting) do run() end
    end)
end

function Storage.RegisterDriver(name, factory)
    Storage.drivers[name] = factory
end

function Storage.DriverFor(tdef)
    if tdef.shared then return Storage.shared end
    return Storage.localDriver
end

local function checkValue(column, value)
    if value == nil then
        if column.notNull and not column.auto then return false, "column " .. column.name .. " cannot be null" end
        return true, nil
    end
    if column.type == "text" then
        if type(value) ~= "string" then return false, "column " .. column.name .. " expects text" end
        if not PLib.Util.IsUtf8(value) then return false, "column " .. column.name .. " expects UTF-8 text" end
        return true, value
    end
    if type(value) == "boolean" then value = value and 1 or 0 end
    if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
        return false, "column " .. column.name .. " expects a number"
    end
    if column.type == "integer" and value % 1 ~= 0 then return false, "column " .. column.name .. " expects an integer" end
    return true, value
end

Storage.CheckValue = checkValue

local function checkRow(tdef, row, partial)
    if type(row) ~= "table" then return nil, "row must be a table" end
    local out = {}
    for key in pairs(row) do
        if not tdef.byName[key] then return nil, "unknown column " .. tostring(key) end
    end
    for _, column in ipairs(tdef.columns) do
        local value = row[column.name]
        if value ~= nil or not partial then
            if value == nil and column.default ~= nil and not partial then value = column.default end
            local ok, normalized = checkValue(column, value)
            if not ok then return nil, normalized end
            out[column.name] = normalized
        end
    end
    return out
end

local function checkCondition(tdef, key, cond)
    local column = tdef.byName[key]
    if not column then return nil, "unknown column " .. tostring(key) end
    local op, value = "=", cond
    if type(cond) == "table" then op, value = cond[1], cond[2] end
    if not OPS[op] then return nil, "invalid operator " .. tostring(op) end
    if op == "in" then
        if type(value) ~= "table" or #value == 0 or #value > MAX_IN then return nil, "invalid IN list" end
        local list = {}
        for i, item in ipairs(value) do
            local ok, normalized = checkValue(column, item)
            if not ok or normalized == nil then return nil, normalized or "null in IN list" end
            list[i] = normalized
        end
        value = list
    elseif op == "contains" then
        if type(value) ~= "string" or column.type ~= "text" then return nil, "contains requires text" end
    elseif value ~= nil then
        local ok, normalized = checkValue(column, value)
        if not ok then return nil, normalized end
        value = normalized
    elseif op ~= "=" and op ~= "!=" then
        return nil, "null comparison requires = or !="
    end
    return { column = key, op = op, value = value }
end

local function checkWhere(tdef, where)
    local out = {}
    if where ~= nil and type(where) ~= "table" then return nil, "where must be a table" end
    for key, cond in pairs(where or {}) do
        if key == "$or" then
            if type(cond) ~= "table" or #cond == 0 or #cond > 8 then return nil, "invalid $or" end
            local group = {}
            for i, entry in ipairs(cond) do
                local k, c = next(entry)
                local checked, err = checkCondition(tdef, k, c)
                if not checked then return nil, err end
                group[i] = checked
            end
            out[#out + 1] = { group = group, column = "~" }
        else
            local checked, err = checkCondition(tdef, key, cond)
            if not checked then return nil, err end
            out[#out + 1] = checked
        end
    end
    table.sort(out, function(a, b) return a.column < b.column end)
    return out
end

local function checkQuery(tdef, query)
    query = query or {}
    local where, err = checkWhere(tdef, query.where)
    if not where then return nil, err end
    local out = { where = where }
    if query.order then
        local column, direction = query.order[1], string.lower(query.order[2] or "asc")
        if not tdef.byName[column] or (direction ~= "asc" and direction ~= "desc") then return nil, "invalid order" end
        out.order = { column, direction }
    end
    if query.limit ~= nil then
        if type(query.limit) ~= "number" or query.limit % 1 ~= 0 or query.limit < 1 or query.limit > MAX_LIMIT then return nil, "invalid limit" end
        out.limit = query.limit
    end
    if query.offset ~= nil then
        if type(query.offset) ~= "number" or query.offset % 1 ~= 0 or query.offset < 0 then return nil, "invalid offset" end
        out.offset = query.offset
    end
    return out
end

Storage.CheckWhere = checkWhere

local function fail(cb, err)
    Log.Error("storage: %s", tostring(err))
    if cb then
        local ok, cbErr = xpcall(cb, debug.traceback, nil, err)
        if not ok then Log.Error("storage callback failed: %s", cbErr) end
    end
end

local function dispatch(name, cb, prepare, method)
    local tdef = Storage.tables[name]
    if not tdef then return fail(cb, "unknown table " .. tostring(name)) end
    local args, err = prepare(tdef)
    if not args then return fail(cb, name .. ": " .. tostring(err)) end
    if not Storage.DriverFor(tdef) then return fail(cb, "storage not initialized") end
    local function run(current, target)
        current[method](current, target, args, function(result, runErr)
            if result == nil and runErr then return fail(cb, name .. ": " .. tostring(runErr)) end
            if cb then
                local ok, cbErr = xpcall(cb, debug.traceback, result)
                if not ok then Log.Error("storage callback failed: %s", cbErr) end
            end
        end)
    end
    local function schedule()
        local target = Storage.tables[name]
        local current = Storage.DriverFor(target)
        if not current.ready then
            current.queue[#current.queue + 1] = schedule
        elseif target.createdOn ~= current then
            target.waiting[#target.waiting + 1] = schedule
        else
            run(current, target)
        end
    end
    schedule()
end

function Storage.Insert(name, row, cb)
    dispatch(name, cb, function(tdef)
        local clean, err = checkRow(tdef, row, false)
        if not clean then return nil, err end
        return { row = clean }
    end, "Insert")
end

function Storage.Upsert(name, row, keys, cb)
    dispatch(name, cb, function(tdef)
        local clean, err = checkRow(tdef, row, false)
        if not clean then return nil, err end
        if type(keys) ~= "table" or #keys == 0 then return nil, "upsert needs key columns" end
        for _, key in ipairs(keys) do
            if clean[key] == nil then return nil, "upsert key " .. tostring(key) .. " missing" end
        end
        return { row = clean, keys = keys }
    end, "Upsert")
end

function Storage.Select(name, query, cb)
    dispatch(name, cb, function(tdef) return checkQuery(tdef, query) end, "Select")
end

function Storage.First(name, where, cb)
    Storage.Select(name, { where = where, limit = 1 }, function(rows, err)
        if cb then cb(rows and rows[1] or nil, err) end
    end)
end

function Storage.Count(name, where, cb)
    dispatch(name, cb, function(tdef)
        local w, err = checkWhere(tdef, where)
        if not w then return nil, err end
        return { where = w }
    end, "Count")
end

function Storage.Update(name, where, values, cb)
    dispatch(name, cb, function(tdef)
        local w, err = checkWhere(tdef, where)
        if not w then return nil, err end
        if #w == 0 then return nil, "update without condition" end
        local clean, rowErr = checkRow(tdef, values, true)
        if not clean then return nil, rowErr end
        return { where = w, values = clean }
    end, "Update")
end

function Storage.Delete(name, where, cb)
    dispatch(name, cb, function(tdef)
        local w, err = checkWhere(tdef, where)
        if not w then return nil, err end
        if #w == 0 then return nil, "delete without condition" end
        return { where = w }
    end, "Delete")
end

-- each sqlite write outside a transaction is its own disk sync
function Storage.Batch(fn, ...)
    local opened = {}
    for _, driver in ipairs({ Storage.localDriver, Storage.shared }) do
        if driver and driver.ready and driver.Begin and not opened[driver] and driver:Begin() then opened[driver] = true end
    end
    local results = { xpcall(fn, debug.traceback, ...) }
    for driver in pairs(opened) do driver:Commit() end
    if not results[1] then
        Log.Error("storage batch failed: %s", tostring(results[2]))
        return false, results[2]
    end
    return true, unpack(results, 2)
end

function Storage.EscapeLike(s)
    return (string.gsub(s, "[\\%%_]", "\\%0"))
end

function Storage.OnReady(id, fn)
    if Storage.shared and Storage.shared.ready then return fn() end
    Storage.waiting[id] = fn
end

function Storage.MarkReady(driver)
    driver.ready = true
    for _, tdef in pairs(Storage.tables) do
        if Storage.DriverFor(tdef) == driver and tdef.createdOn ~= driver then Storage.Prepare(driver, tdef) end
    end
    local queue = driver.queue
    driver.queue = {}
    for _, run in ipairs(queue) do run() end
    if driver == Storage.shared then
        for id, fn in pairs(Storage.waiting) do
            Storage.waiting[id] = nil
            local ok, err = xpcall(fn, debug.traceback)
            if not ok then Log.Error("storage ready callback %s failed: %s", tostring(id), err) end
        end
    end
end

local function readSettings()
    if not file.Exists(SETTINGS_FILE, "DATA") then
        file.CreateDir("p_lib")
        file.Write(SETTINGS_FILE, util.TableToJSON({
            driver = "sqlite",
            host = "127.0.0.1",
            port = 3306,
            user = "",
            password = "",
            database = "",
        }, true))
        return { driver = "sqlite" }
    end
    local data = util.JSONToTable(file.Read(SETTINGS_FILE, "DATA") or "")
    if type(data) ~= "table" then
        Log.Error("data/%s is not valid JSON: using SQLite", SETTINGS_FILE)
        return { driver = "sqlite" }
    end
    return data
end

local function useLocal(name)
    Storage.shared = Storage.localDriver
    Storage.sharedName = name
    Storage.MarkReady(Storage.shared)
end

function Storage.Init()
    local settings = readSettings()
    local name = string.lower(tostring(settings.driver or "sqlite"))
    if name == "memory" then
        Storage.localDriver = Storage.drivers.memory({})
        Storage.MarkReady(Storage.localDriver)
        return useLocal("memory")
    end
    Storage.localDriver = Storage.drivers.sqlite({})
    Storage.MarkReady(Storage.localDriver)
    if name == "sqlite" then return useLocal("sqlite") end
    local factory = Storage.drivers[name]
    if not factory then
        Log.Error("unknown storage driver '%s' in data/%s: using SQLite", name, SETTINGS_FILE)
        return useLocal("sqlite")
    end
    local driver = factory(settings, function(err)
        Log.Error("%s unavailable (%s): shared tables use the local SQLite database until it is fixed", name, tostring(err))
        local pending = Storage.shared and Storage.shared.queue or {}
        if Storage.shared then Storage.shared.queue = {} end
        Storage.shared = Storage.localDriver
        Storage.sharedName = "sqlite"
        Storage.MarkReady(Storage.shared)
        for _, run in ipairs(pending) do run() end
    end)
    if driver then
        Storage.shared = driver
        Storage.sharedName = name
    end
end
