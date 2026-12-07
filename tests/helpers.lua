local World = require("mocks.world")

local helpers = {}

function helpers.world(opts)
    local w = World.new(opts)
    w:Boot()
    return w, w.server.env.PLib
end

function helpers.noErrors(w)
    local errors = w:Errors()
    if #errors > 0 then error("unexpected errors:\n" .. table.concat(errors, "\n"), 2) end
end

function helpers.noLuaErrors(w)
    local out = {}
    for _, e in ipairs(w.errors) do out[#out + 1] = e.realm .. ": " .. e.text end
    if #out > 0 then error("unexpected Lua errors:\n" .. table.concat(out, "\n"), 2) end
end

-- Lua errors, plus failures p_lib caught and logged (net handlers, hooks, callbacks).
function helpers.noFailures(w)
    local out = {}
    for _, e in ipairs(w.errors) do out[#out + 1] = e.realm .. ": " .. e.text end
    for _, entry in ipairs(w.logs) do
        if string.find(entry.text, " failed: ", 1, true) or string.find(entry.text, "failed to load", 1, true) then
            out[#out + 1] = entry.realm .. ": " .. entry.text
        end
    end
    if #out > 0 then error("unexpected failures:\n" .. table.concat(out, "\n"), 2) end
end

function helpers.pure()
    local w = World.new({ roots = { World.Prefix() .. "p_lib/lua/" } })
    w:Boot()
    return w.server.env.PLib, w
end

return helpers
