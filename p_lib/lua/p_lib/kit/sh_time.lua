local Time = {}
PLib.Time = Time

local floor, abs = math.floor, math.abs

Time.PERMANENT = -1
Time.MAX_SECONDS = 100 * 365 * 86400

local UNITS = {
    s = 1, sec = 1, secs = 1, second = 1, seconds = 1,
    m = 60, min = 60, mins = 60, minute = 60, minutes = 60, mn = 60,
    h = 3600, hr = 3600, hrs = 3600, hour = 3600, hours = 3600,
    d = 86400, day = 86400, days = 86400, j = 86400, jour = 86400, jours = 86400,
    w = 604800, week = 604800, weeks = 604800, sem = 604800, semaine = 604800, semaines = 604800,
    mo = 2592000, month = 2592000, months = 2592000, mois = 2592000,
    y = 31536000, year = 31536000, years = 31536000, a = 31536000, an = 31536000, ans = 31536000,
}

local PERMANENT = { perm = true, permanent = true, never = true, forever = true, jamais = true }

function Time.ParseDuration(text, defaultUnit)
    local factor = UNITS[defaultUnit or "s"] or 1
    if type(text) == "number" then
        if text ~= text or text < 0 or text % 1 ~= 0 then return nil end
        return math.min(text * factor, Time.MAX_SECONDS)
    end
    if type(text) ~= "string" then return nil end
    text = string.lower(string.gsub(text, "%s+", ""))
    if text == "" or #text > 32 then return nil end
    if PERMANENT[text] then return Time.PERMANENT end
    if string.find(text, "^%d+$") then return math.min(tonumber(text) * factor, Time.MAX_SECONDS) end
    local total, consumed = 0, 0
    for amount, unit in string.gmatch(text, "(%d+)(%a+)") do
        local seconds = UNITS[unit]
        if not seconds then return nil end
        total = total + tonumber(amount) * seconds
        consumed = consumed + #amount + #unit
    end
    if consumed ~= #text or total <= 0 then return nil end
    return math.min(total, Time.MAX_SECONDS)
end

local STEPS = {
    { 31536000, "years" },
    { 2592000, "months" },
    { 604800, "weeks" },
    { 86400, "days" },
    { 3600, "hours" },
    { 60, "minutes" },
    { 1, "seconds" },
}

function Time.FormatDuration(seconds, opts)
    opts = opts or {}
    seconds = floor(tonumber(seconds) or 0)
    if seconds == Time.PERMANENT then return PLib.L("time.permanent", nil, opts.lang) end
    local parts, maxParts = {}, opts.parts or 2
    local style = opts.short and "time.short." or "time.long."
    for _, step in ipairs(STEPS) do
        if seconds >= step[1] and #parts < maxParts then
            local n = floor(seconds / step[1])
            seconds = seconds - n * step[1]
            parts[#parts + 1] = PLib.L(style .. step[2], { n = n }, opts.lang)
        elseif #parts > 0 then
            break
        end
    end
    if #parts == 0 then return PLib.L(style .. "seconds", { n = 0 }, opts.lang) end
    return table.concat(parts, " ")
end

function Time.Clock(seconds, alwaysHours)
    seconds = floor(math.max(0, tonumber(seconds) or 0))
    local h, m, s = floor(seconds / 3600), floor(seconds / 60) % 60, seconds % 60
    if h > 0 or alwaysHours then return string.format("%d:%02d:%02d", h, m, s) end
    return string.format("%d:%02d", m, s)
end

function Time.Relative(timestamp, now, lang)
    now = now or os.time()
    local delta = timestamp - now
    if abs(delta) < 10 then return PLib.L("time.now", nil, lang) end
    local text = Time.FormatDuration(abs(delta), { parts = 1, lang = lang })
    return PLib.L(delta > 0 and "time.in" or "time.ago", { duration = text }, lang)
end
