local Format = {}
PLib.Format = Format

local floor, abs = math.floor, math.abs

local NBSP = "\194\160"
local NNBSP = "\226\128\175"

local LOCALES = {
    en = { group = ",", decimal = "." },
    fr = { group = NNBSP, decimal = ",", unitSpace = true },
    de = { group = ".", decimal = ",", unitSpace = true },
    es = { group = ".", decimal = ",", unitSpace = true },
    it = { group = ".", decimal = ",", unitSpace = true },
    pt = { group = ".", decimal = ",", unitSpace = true },
    nl = { group = ".", decimal = ",", unitSpace = true },
    ru = { group = NBSP, decimal = ",", unitSpace = true },
    uk = { group = NBSP, decimal = ",", unitSpace = true },
    pl = { group = NBSP, decimal = ",", unitSpace = true },
    cs = { group = NBSP, decimal = ",", unitSpace = true },
    sv = { group = NBSP, decimal = ",", unitSpace = true },
    tr = { group = ".", decimal = ",", unitSpace = true },
}

function Format.Locale(code)
    code = string.lower(code or PLib.I18n.GetLanguage())
    return LOCALES[code] or LOCALES[string.match(code, "^(%a+)") or ""] or LOCALES.en
end

function Format.RegisterLocale(code, def)
    LOCALES[string.lower(code)] = def
end

local function group(digits, separator)
    local len = #digits
    if len <= 3 then return digits end
    local head = len % 3
    local parts = {}
    if head > 0 then parts[1] = string.sub(digits, 1, head) end
    for i = head + 1, len, 3 do parts[#parts + 1] = string.sub(digits, i, i + 2) end
    return table.concat(parts, separator)
end

function Format.Number(n, decimals, code)
    n = tonumber(n) or 0
    if n ~= n or n == math.huge or n == -math.huge then return tostring(n) end
    local locale = Format.Locale(code)
    decimals = math.min(20, math.max(0, math.floor(tonumber(decimals) or 0))) + 0
    local text = string.format("%." .. decimals .. "f", abs(n))
    local int, frac = string.match(text, "^(%d+)%.?(%d*)$")
    local out = group(int, locale.group)
    if frac ~= "" then out = out .. locale.decimal .. frac end
    if n < 0 and string.find(text, "[1-9]") then out = "-" .. out end
    return out
end

local COMPACT = { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "k" } }

function Format.Compact(n, code)
    n = tonumber(n) or 0
    local locale = Format.Locale(code)
    local a = abs(n)
    for _, step in ipairs(COMPACT) do
        if a >= step[1] then
            local value = n / step[1]
            local decimals = abs(value) < 10 and 1 or 0
            local text = Format.Number(value, decimals, code)
            text = string.gsub(text, "[%.,]0$", "")
            return text .. (locale.unitSpace and NBSP or "") .. step[2]
        end
    end
    return Format.Number(n, 0, code)
end

function Format.Percent(fraction, decimals, code)
    local locale = Format.Locale(code)
    return Format.Number((tonumber(fraction) or 0) * 100, decimals or 0, code) .. (locale.unitSpace and NBSP or "") .. "%"
end

local BYTES = { "B", "KB", "MB", "GB", "TB" }

function Format.Bytes(n, code)
    n = tonumber(n) or 0
    local i = 1
    while abs(n) >= 1024 and i < #BYTES do
        n = n / 1024
        i = i + 1
    end
    return Format.Number(n, i == 1 and 0 or 1, code) .. NBSP .. BYTES[i]
end

function Format.Money(amount, code)
    local Capabilities = PLib.Capabilities
    local economy = Capabilities and Capabilities.Get("economy")
    if economy and economy.Format then
        local ok, text = pcall(economy.Format, amount)
        if ok and type(text) == "string" then return text end
    end
    return "$" .. Format.Number(amount, 0, code)
end
