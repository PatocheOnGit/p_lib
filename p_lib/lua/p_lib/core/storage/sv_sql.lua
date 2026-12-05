local Storage = PLib.Storage

local SQL = {}
Storage.SQL = SQL

function SQL.CastRows(tdef, rows)
    for _, row in ipairs(rows) do
        for key, value in pairs(row) do
            local column = tdef.byName[key]
            if column and column.type ~= "text" and type(value) == "string" then row[key] = tonumber(value) end
            if value == "NULL" and column and column.type == "text" and not column.notNull then row[key] = nil end
        end
    end
    return rows
end

local function buildCondition(cond, params, quote, escapeClause)
    local column = quote(cond.column)
    if cond.op == "in" then
        local marks = {}
        for j, value in ipairs(cond.value) do
            marks[j] = "?"
            params[#params + 1] = value
        end
        return column .. " IN (" .. table.concat(marks, ",") .. ")"
    elseif cond.op == "contains" then
        params[#params + 1] = "%" .. Storage.EscapeLike(cond.value) .. "%"
        return column .. " LIKE ? " .. escapeClause
    elseif cond.value == nil then
        return column .. (cond.op == "=" and " IS NULL" or " IS NOT NULL")
    end
    params[#params + 1] = cond.value
    return column .. " " .. (cond.op == "!=" and "<>" or cond.op) .. " ?"
end

function SQL.Where(where, params, quote, escapeClause)
    if #where == 0 then return "" end
    local parts = {}
    for i, cond in ipairs(where) do
        if cond.group then
            local any = {}
            for j, sub in ipairs(cond.group) do any[j] = buildCondition(sub, params, quote, escapeClause) end
            parts[i] = "(" .. table.concat(any, " OR ") .. ")"
        else
            parts[i] = buildCondition(cond, params, quote, escapeClause)
        end
    end
    return " WHERE " .. table.concat(parts, " AND ")
end

function SQL.Select(tdef, q, params, quote, escapeClause)
    local query = "SELECT * FROM " .. quote(tdef.name) .. SQL.Where(q.where, params, quote, escapeClause)
    if q.order then query = query .. " ORDER BY " .. quote(q.order[1]) .. " " .. string.upper(q.order[2]) end
    if q.limit then
        query = query .. " LIMIT " .. q.limit
        if q.offset then query = query .. " OFFSET " .. q.offset end
    end
    return query
end

function SQL.InsertParts(tdef, row, quote)
    local cols, marks, params = {}, {}, { n = 0 }
    for _, column in ipairs(tdef.columns) do
        local value = row[column.name]
        if value ~= nil then
            cols[#cols + 1] = quote(column.name)
            marks[#marks + 1] = "?"
            params.n = params.n + 1
            params[params.n] = value
        end
    end
    return cols, marks, params
end

function SQL.UpdateParts(tdef, values, quote)
    local set, params = {}, {}
    for _, column in ipairs(tdef.columns) do
        local value = values[column.name]
        if value ~= nil then
            set[#set + 1] = quote(column.name) .. " = ?"
            params[#params + 1] = value
        end
    end
    return set, params
end
