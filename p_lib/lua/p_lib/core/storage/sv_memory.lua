local Storage = PLib.Storage

local Driver = {}
Driver.__index = Driver

local function copy(row)
    local out = {}
    for k, v in pairs(row) do out[k] = v end
    return out
end

local function test(value, cond)
    local target, op = cond.value, cond.op
    if op == "=" then return value == target end
    if op == "!=" then return value ~= target end
    if op == "in" then
        for _, item in ipairs(target) do
            if item == value then return true end
        end
        return false
    end
    if op == "contains" then
        return type(value) == "string" and string.find(string.lower(value), string.lower(target), 1, true) ~= nil
    end
    if value == nil then return false end
    if op == "<" then return value < target end
    if op == "<=" then return value <= target end
    if op == ">" then return value > target end
    if op == ">=" then return value >= target end
    return false
end

local function matches(row, where)
    for _, cond in ipairs(where) do
        if cond.group then
            local any = false
            for _, sub in ipairs(cond.group) do
                if test(row[sub.column], sub) then
                    any = true
                    break
                end
            end
            if not any then return false end
        elseif not test(row[cond.column], cond) then
            return false
        end
    end
    return true
end

local function keyOf(row, columns)
    local parts = {}
    for i, name in ipairs(columns) do
        local value = row[name]
        if value == nil then return nil end
        parts[i] = type(value) .. ":" .. tostring(value)
    end
    return table.concat(parts, "|")
end

local function conflicts(tdef, rows, row, ignore)
    local groups = { tdef.primary }
    for _, list in ipairs(tdef.unique) do groups[#groups + 1] = list end
    for _, columns in ipairs(groups) do
        local key = keyOf(row, columns)
        if key then
            for _, other in ipairs(rows) do
                if other ~= ignore and keyOf(other, columns) == key then
                    return "UNIQUE constraint failed: " .. tdef.name .. "." .. table.concat(columns, ",")
                end
            end
        end
    end
end

function Driver:CreateTable(tdef, done)
    if not self.data[tdef.name] then self.data[tdef.name] = { rows = {}, nextId = 1 } end
    if done then done() end
end

function Driver:InsertSync(tdef, row)
    local store = self.data[tdef.name]
    row = copy(row)
    for _, column in ipairs(tdef.columns) do
        if column.auto and row[column.name] == nil then row[column.name] = store.nextId end
    end
    local err = conflicts(tdef, store.rows, row)
    if err then error(err, 0) end
    for _, column in ipairs(tdef.columns) do
        if column.auto and row[column.name] >= store.nextId then store.nextId = row[column.name] + 1 end
    end
    store.rows[#store.rows + 1] = row
    for _, column in ipairs(tdef.columns) do
        if column.auto then return row[column.name] end
    end
    return 0
end

local function protect(cb, fn)
    local ok, result = pcall(fn)
    if ok then cb(result) else cb(nil, result) end
end

function Driver:Insert(tdef, args, cb)
    protect(cb, function() return self:InsertSync(tdef, args.row) end)
end

function Driver:Upsert(tdef, args, cb)
    protect(cb, function()
        local where = {}
        for i, key in ipairs(args.keys) do where[i] = { column = key, op = "=", value = args.row[key] } end
        for _, existing in ipairs(self.data[tdef.name].rows) do
            if matches(existing, where) then
                for k, v in pairs(args.row) do existing[k] = v end
                return true
            end
        end
        self:InsertSync(tdef, args.row)
        return true
    end)
end

function Driver:Select(tdef, q, cb)
    protect(cb, function()
        local out = {}
        for _, row in ipairs(self.data[tdef.name].rows) do
            if matches(row, q.where) then out[#out + 1] = copy(row) end
        end
        if q.order then
            local column, desc = q.order[1], q.order[2] == "desc"
            table.sort(out, function(a, b)
                local va, vb = a[column], b[column]
                if va == vb then return false end
                if va == nil then return not desc end
                if vb == nil then return desc end
                if desc then return va > vb end
                return va < vb
            end)
        end
        if q.limit then
            local first, sliced = (q.offset or 0) + 1, {}
            for i = first, math.min(#out, first + q.limit - 1) do sliced[#sliced + 1] = out[i] end
            out = sliced
        end
        return out
    end)
end

function Driver:Count(tdef, args, cb)
    protect(cb, function()
        local n = 0
        for _, row in ipairs(self.data[tdef.name].rows) do
            if matches(row, args.where) then n = n + 1 end
        end
        return n
    end)
end

function Driver:Update(tdef, args, cb)
    protect(cb, function()
        local n = 0
        local rows = self.data[tdef.name].rows
        for _, row in ipairs(rows) do
            if matches(row, args.where) then
                local updated = copy(row)
                for k, v in pairs(args.values) do updated[k] = v end
                local err = conflicts(tdef, rows, updated, row)
                if err then error(err, 0) end
                for k, v in pairs(args.values) do row[k] = v end
                n = n + 1
            end
        end
        return n
    end)
end

function Driver:Delete(tdef, args, cb)
    protect(cb, function()
        local kept, n = {}, 0
        for _, row in ipairs(self.data[tdef.name].rows) do
            if matches(row, args.where) then n = n + 1 else kept[#kept + 1] = row end
        end
        self.data[tdef.name].rows = kept
        return n
    end)
end

Storage.RegisterDriver("memory", function()
    return setmetatable({ queue = {}, ready = false, data = {}, name = "memory" }, Driver)
end)
