local Storage = PLib.Storage
local SQL = Storage.SQL

local TYPES = { integer = "INTEGER", text = "TEXT", real = "REAL" }
local ESCAPE = "ESCAPE '\\'"
local unpack = unpack or table.unpack

local function quote(name)
    return "\"" .. name .. "\""
end

local function literal(value)
    if type(value) == "number" then return string.format("%.17g", value) end
    if type(value) == "boolean" then return value and "1" or "0" end
    return sql.SQLStr(tostring(value))
end

local function execute(query, params)
    local result
    if sql.QueryTyped then
        result = sql.QueryTyped(query, unpack(params, 1, params.n or #params))
    else
        local i = 0
        result = sql.Query((string.gsub(query, "%?", function()
            i = i + 1
            return literal(params[i])
        end)))
    end
    if result == false then error("SQLite: " .. tostring(sql.LastError()), 0) end
    return result or {}
end

local Driver = {}
Driver.__index = Driver

local function columnDef(column, inlinePrimary)
    local def = quote(column.name) .. " " .. TYPES[column.type]
    if inlinePrimary and column.primary then
        def = def .. " PRIMARY KEY"
        if column.auto then def = def .. " AUTOINCREMENT" end
    elseif column.notNull then
        def = def .. " NOT NULL"
    end
    if column.default ~= nil then def = def .. " DEFAULT " .. literal(column.default) end
    return def
end

function Driver:CreateTable(tdef, done)
    local ok, err = pcall(function()
        local defs = {}
        local inlinePrimary = #tdef.primary == 1
        for i, column in ipairs(tdef.columns) do defs[i] = columnDef(column, inlinePrimary) end
        if not inlinePrimary then
            local cols = {}
            for i, name in ipairs(tdef.primary) do cols[i] = quote(name) end
            defs[#defs + 1] = "PRIMARY KEY (" .. table.concat(cols, ",") .. ")"
        end
        execute("CREATE TABLE IF NOT EXISTS " .. quote(tdef.name) .. " (" .. table.concat(defs, ", ") .. ")", {})
        local existing = {}
        for _, row in ipairs(execute("PRAGMA table_info(" .. quote(tdef.name) .. ")", {})) do
            if row.name then existing[row.name] = true end
        end
        if next(existing) then
            for _, column in ipairs(tdef.columns) do
                if not existing[column.name] and not column.primary then
                    local def = quote(column.name) .. " " .. TYPES[column.type]
                    if column.default ~= nil then
                        if column.notNull then def = def .. " NOT NULL" end
                        def = def .. " DEFAULT " .. literal(column.default)
                    end
                    execute("ALTER TABLE " .. quote(tdef.name) .. " ADD COLUMN " .. def, {})
                    PLib.Log.Info("added column %s to %s", column.name, tdef.name)
                end
            end
        end
        local function index(list, unique)
            local cols = {}
            for i, name in ipairs(list) do cols[i] = quote(name) end
            local indexName = quote((unique and "uq_" or "ix_") .. tdef.name .. "_" .. table.concat(list, "_"))
            execute("CREATE " .. (unique and "UNIQUE " or "") .. "INDEX IF NOT EXISTS " .. indexName .. " ON " .. quote(tdef.name) .. " (" .. table.concat(cols, ",") .. ")", {})
        end
        for _, list in ipairs(tdef.indexes) do index(list, false) end
        for _, list in ipairs(tdef.unique) do index(list, true) end
    end)
    if not ok then PLib.Log.Error("could not prepare table %s: %s", tdef.name, tostring(err)) end
    if done then done() end
end

local function protect(cb, fn)
    local ok, result = pcall(fn)
    if ok then cb(result) else cb(nil, result) end
end

function Driver:Insert(tdef, args, cb)
    protect(cb, function()
        local cols, marks, params = SQL.InsertParts(tdef, args.row, quote)
        execute("INSERT INTO " .. quote(tdef.name) .. " (" .. table.concat(cols, ",") .. ") VALUES (" .. table.concat(marks, ",") .. ")", params)
        local row = execute("SELECT last_insert_rowid() AS id", {})[1]
        return row and tonumber(row.id) or 0
    end)
end

function Driver:Upsert(tdef, args, cb)
    protect(cb, function()
        local cols, marks, params = SQL.InsertParts(tdef, args.row, quote)
        local isKey, keys, set = {}, {}, {}
        for i, key in ipairs(args.keys) do
            isKey[key] = true
            keys[i] = quote(key)
        end
        for _, column in ipairs(tdef.columns) do
            if not isKey[column.name] and args.row[column.name] ~= nil then
                set[#set + 1] = quote(column.name) .. " = excluded." .. quote(column.name)
            end
        end
        local query = "INSERT INTO " .. quote(tdef.name) .. " (" .. table.concat(cols, ",") .. ") VALUES (" .. table.concat(marks, ",") .. ") ON CONFLICT (" .. table.concat(keys, ",") .. ") DO "
        query = query .. (#set > 0 and ("UPDATE SET " .. table.concat(set, ", ")) or "NOTHING")
        execute(query, params)
        return true
    end)
end

function Driver:Select(tdef, q, cb)
    protect(cb, function()
        local params = {}
        local query = SQL.Select(tdef, q, params, quote, ESCAPE)
        params.n = #params
        return SQL.CastRows(tdef, execute(query, params))
    end)
end

function Driver:Count(tdef, args, cb)
    protect(cb, function()
        local params = {}
        local query = "SELECT COUNT(*) AS n FROM " .. quote(tdef.name) .. SQL.Where(args.where, params, quote, ESCAPE)
        params.n = #params
        local row = execute(query, params)[1]
        return row and tonumber(row.n) or 0
    end)
end

function Driver:Update(tdef, args, cb)
    protect(cb, function()
        local set, params = SQL.UpdateParts(tdef, args.values, quote)
        if #set == 0 then return 0 end
        local query = "UPDATE " .. quote(tdef.name) .. " SET " .. table.concat(set, ", ") .. SQL.Where(args.where, params, quote, ESCAPE)
        params.n = #params
        execute(query, params)
        local row = execute("SELECT changes() AS n", {})[1]
        return row and tonumber(row.n) or 0
    end)
end

function Driver:Delete(tdef, args, cb)
    protect(cb, function()
        local params = {}
        local query = "DELETE FROM " .. quote(tdef.name) .. SQL.Where(args.where, params, quote, ESCAPE)
        params.n = #params
        execute(query, params)
        local row = execute("SELECT changes() AS n", {})[1]
        return row and tonumber(row.n) or 0
    end)
end

-- sv.db is shared with every addon, if one already opened a transaction we just run inside it
function Driver:Begin()
    if self.depth > 0 then
        self.depth = self.depth + 1
        return true
    end
    if sql.Query("BEGIN") == false then return false end
    self.depth = 1
    return true
end

function Driver:Commit()
    if self.depth <= 0 then return end
    self.depth = self.depth - 1
    if self.depth == 0 and sql.Query("COMMIT") == false then
        PLib.Log.Error("SQLite: commit failed (%s)", tostring(sql.LastError()))
    end
end

Storage.RegisterDriver("sqlite", function()
    return setmetatable({ queue = {}, ready = false, name = "sqlite", depth = 0 }, Driver)
end)
