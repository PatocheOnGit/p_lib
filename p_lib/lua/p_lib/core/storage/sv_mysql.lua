local Storage = PLib.Storage
local SQL = Storage.SQL
local Log = PLib.Log

local ESCAPE = "ESCAPE '\\\\'"

local function quote(name)
    return "`" .. name .. "`"
end

local Driver = {}
Driver.__index = Driver

local function columnType(column, indexed)
    if column.type == "integer" then return "BIGINT" end
    if column.type == "real" then return "DOUBLE" end
    if column.long and not indexed then return "TEXT" end
    return "VARCHAR(" .. (column.size or 255) .. ")"
end

function Driver:Run(query, params, cb, wantId)
    local statement = self.db:prepare(query)
    for i = 1, params.n or #params do
        local value = params[i]
        if value == nil then
            statement:setNull(i)
        elseif type(value) == "number" then
            statement:setNumber(i, value)
        elseif type(value) == "boolean" then
            statement:setBool(i, value)
        else
            statement:setString(i, tostring(value))
        end
    end
    statement.onSuccess = function(q, data)
        if wantId then return cb(q:lastInsert()) end
        cb(data or {}, nil, q:affectedRows())
    end
    statement.onError = function(_, err)
        cb(nil, "MySQL: " .. tostring(err))
    end
    statement:start()
end

local function columnDef(self, column, indexed)
    local def = quote(column.name) .. " " .. columnType(column, indexed)
    if column.notNull then def = def .. " NOT NULL" end
    if column.auto then def = def .. " AUTO_INCREMENT" end
    if column.default ~= nil and not (column.long and not indexed) then
        def = def .. " DEFAULT " .. (type(column.default) == "number" and string.format("%.17g", column.default) or ("'" .. self.db:escape(tostring(column.default)) .. "'"))
    end
    return def
end

function Driver:CreateTable(tdef, done)
    done = done or function() end
    local indexed = {}
    for _, name in ipairs(tdef.primary) do indexed[name] = true end
    for _, list in ipairs(tdef.indexes) do for _, name in ipairs(list) do indexed[name] = true end end
    for _, list in ipairs(tdef.unique) do for _, name in ipairs(list) do indexed[name] = true end end
    local defs = {}
    for i, column in ipairs(tdef.columns) do defs[i] = columnDef(self, column, indexed[column.name]) end
    local primary = {}
    for i, name in ipairs(tdef.primary) do primary[i] = quote(name) end
    defs[#defs + 1] = "PRIMARY KEY (" .. table.concat(primary, ",") .. ")"
    local function index(list, unique)
        local cols = {}
        for i, name in ipairs(list) do cols[i] = quote(name) end
        defs[#defs + 1] = (unique and "UNIQUE " or "") .. "INDEX " .. quote((unique and "uq_" or "ix_") .. table.concat(list, "_")) .. " (" .. table.concat(cols, ",") .. ")"
    end
    for _, list in ipairs(tdef.indexes) do index(list, false) end
    for _, list in ipairs(tdef.unique) do index(list, true) end
    local query = "CREATE TABLE IF NOT EXISTS " .. quote(tdef.name) .. " (" .. table.concat(defs, ", ") .. ") CHARACTER SET utf8mb4"
    self:Run(query, {}, function(_, err)
        if err then
            Log.Error("could not create table %s: %s", tdef.name, err)
            return done()
        end
        self:Run("SHOW COLUMNS FROM " .. quote(tdef.name), {}, function(rows, showErr)
            if not rows then
                Log.Error("could not inspect table %s: %s", tdef.name, tostring(showErr))
                return done()
            end
            local existing = {}
            for _, row in ipairs(rows) do existing[row.Field or row.field] = true end
            local missing = {}
            for _, column in ipairs(tdef.columns) do
                if not existing[column.name] and not column.primary then missing[#missing + 1] = column end
            end
            local left = #missing
            if left == 0 then return done() end
            for _, column in ipairs(missing) do
                local def = columnDef(self, column, indexed[column.name])
                if column.notNull and column.default == nil then def = string.gsub(def, " NOT NULL", "") end
                self:Run("ALTER TABLE " .. quote(tdef.name) .. " ADD COLUMN " .. def, {}, function(_, alterErr)
                    if alterErr then Log.Error("could not add column %s to %s: %s", column.name, tdef.name, alterErr) end
                    left = left - 1
                    if left == 0 then done() end
                end)
            end
        end)
    end)
end

function Driver:Insert(tdef, args, cb)
    local cols, marks, params = SQL.InsertParts(tdef, args.row, quote)
    self:Run("INSERT INTO " .. quote(tdef.name) .. " (" .. table.concat(cols, ",") .. ") VALUES (" .. table.concat(marks, ",") .. ")", params, cb, true)
end

function Driver:Upsert(tdef, args, cb)
    local cols, marks, params = SQL.InsertParts(tdef, args.row, quote)
    local isKey, set = {}, {}
    for _, key in ipairs(args.keys) do isKey[key] = true end
    for _, column in ipairs(tdef.columns) do
        if not isKey[column.name] and args.row[column.name] ~= nil then
            set[#set + 1] = quote(column.name) .. " = VALUES(" .. quote(column.name) .. ")"
        end
    end
    local query = "INSERT INTO " .. quote(tdef.name) .. " (" .. table.concat(cols, ",") .. ") VALUES (" .. table.concat(marks, ",") .. ")"
    if #set > 0 then
        query = query .. " ON DUPLICATE KEY UPDATE " .. table.concat(set, ", ")
    else
        query = "INSERT IGNORE" .. string.sub(query, 7)
    end
    self:Run(query, params, function(_, err) cb(err == nil or nil, err) end)
end

function Driver:Select(tdef, q, cb)
    local params = {}
    local query = SQL.Select(tdef, q, params, quote, ESCAPE)
    params.n = #params
    self:Run(query, params, function(rows, err)
        if not rows then return cb(nil, err) end
        cb(SQL.CastRows(tdef, rows))
    end)
end

function Driver:Count(tdef, args, cb)
    local params = {}
    local query = "SELECT COUNT(*) AS n FROM " .. quote(tdef.name) .. SQL.Where(args.where, params, quote, ESCAPE)
    params.n = #params
    self:Run(query, params, function(rows, err)
        if not rows then return cb(nil, err) end
        cb(rows[1] and tonumber(rows[1].n) or 0)
    end)
end

function Driver:Update(tdef, args, cb)
    local set, params = SQL.UpdateParts(tdef, args.values, quote)
    if #set == 0 then return cb(0) end
    local query = "UPDATE " .. quote(tdef.name) .. " SET " .. table.concat(set, ", ") .. SQL.Where(args.where, params, quote, ESCAPE)
    params.n = #params
    self:Run(query, params, function(rows, err, affected)
        if not rows then return cb(nil, err) end
        cb(affected or 0)
    end)
end

function Driver:Delete(tdef, args, cb)
    local params = {}
    local query = "DELETE FROM " .. quote(tdef.name) .. SQL.Where(args.where, params, quote, ESCAPE)
    params.n = #params
    self:Run(query, params, function(rows, err, affected)
        if not rows then return cb(nil, err) end
        cb(affected or 0)
    end)
end

Storage.RegisterDriver("mysql", function(settings, onFailure)
    local ok = pcall(require, "mysqloo")
    if not ok or not mysqloo then
        onFailure("the MySQLOO module is not installed: put " .. PLib.Util.BinaryModule("mysqloo") .. " in garrysmod/lua/bin (this server is " .. PLib.Util.Platform() .. ")")
        return nil
    end
    local driver = setmetatable({ queue = {}, ready = false, name = "mysql" }, Driver)
    local db = mysqloo.connect(tostring(settings.host or "127.0.0.1"), tostring(settings.user or ""), tostring(settings.password or ""), tostring(settings.database or ""), tonumber(settings.port) or 3306)
    driver.db = db
    if db.setAutoReconnect then db:setAutoReconnect(true) end
    if db.setCharacterSet then db:setCharacterSet("utf8mb4") end
    db.onConnected = function()
        Log.Info("connected to MySQL database %s", tostring(settings.database))
        Storage.MarkReady(driver)
    end
    db.onConnectionFailed = function(_, err)
        if driver.ready then return end
        onFailure(err)
    end
    db:connect()
    return driver
end)
