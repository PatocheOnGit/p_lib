local LEVEL_COLORS = {
    debug = Color(150, 150, 150),
    info = Color(220, 230, 240),
    warn = Color(255, 190, 60),
    error = Color(255, 90, 90),
}

local DEFAULT_COLOR = Color(124, 158, 255)

local debugVar = CreateConVar(SERVER and "p_lib_debug" or "p_lib_debug_cl", "0", FCVAR_ARCHIVE, "p_lib: print debug logs (0/1)")

local function write(state, level, fmt, ...)
    local text = select("#", ...) > 0 and string.format(fmt, ...) or fmt
    MsgC(state.color, "[" .. state.name .. "] ", LEVEL_COLORS[level], text, "\n")
    local sink = PLib.LogSink
    if sink then sink(state.name, level, text) end
end

function PLib.Logger(name, color)
    local state = { name = name, color = color or DEFAULT_COLOR }
    return {
        name = name,
        Debug = function(fmt, ...)
            if debugVar:GetBool() then write(state, "debug", fmt, ...) end
        end,
        Info = function(fmt, ...) write(state, "info", fmt, ...) end,
        Warn = function(fmt, ...) write(state, "warn", fmt, ...) end,
        Error = function(fmt, ...) write(state, "error", fmt, ...) end,
    }
end

PLib.Log = PLib.Logger("p_lib")

function PLib.DebugEnabled()
    return debugVar:GetBool()
end
