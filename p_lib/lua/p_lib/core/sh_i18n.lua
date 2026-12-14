local I18n = { phrases = {}, languages = {}, order = {} }
PLib.I18n = I18n

local Util = PLib.Util
local FALLBACK = "en"
local CODE_PATTERN = "^[%a][%a%-_]*$"
local NS_PATTERN = "^[%a][%w_]*$"
local CATEGORIES = { zero = true, one = true, two = true, few = true, many = true, other = true }

local clientLanguage = CLIENT and CreateClientConVar("p_lib_language", "", true, false, "p_lib: interface language (empty = server default)")

local floor = math.floor

local function slavic(n)
    local i = floor(n)
    if i ~= n then return "other" end
    local m10, m100 = i % 10, i % 100
    if m10 == 1 and m100 ~= 11 then return "one" end
    if m10 >= 2 and m10 <= 4 and (m100 < 12 or m100 > 14) then return "few" end
    return "many"
end

local RULES = {
    one_other = function(n) return n == 1 and "one" or "other" end,
    zero_one = function(n) return (n >= 0 and n < 2) and "one" or "other" end,
    other = function() return "other" end,
    slavic = slavic,
    polish = function(n)
        local i = floor(n)
        if i ~= n then return "other" end
        if i == 1 then return "one" end
        local m10, m100 = i % 10, i % 100
        if m10 >= 2 and m10 <= 4 and (m100 < 12 or m100 > 14) then return "few" end
        return "many"
    end,
    czech = function(n)
        if n == 1 then return "one" end
        if n >= 2 and n <= 4 and floor(n) == n then return "few" end
        if floor(n) ~= n then return "many" end
        return "other"
    end,
}

local LANGUAGE_RULES = {
    en = "one_other", de = "one_other", es = "one_other", it = "one_other", nl = "one_other", sv = "one_other",
    da = "one_other", no = "one_other", fi = "one_other", el = "one_other", hu = "one_other", tr = "one_other",
    bg = "one_other", et = "one_other", ["pt-pt"] = "one_other",
    fr = "zero_one", pt = "zero_one", ["pt-br"] = "zero_one",
    ru = "slavic", uk = "slavic", be = "slavic", hr = "slavic", sr = "slavic",
    pl = "polish", cs = "czech", sk = "czech",
    ja = "other", ko = "other", zh = "other", ["zh-cn"] = "other", ["zh-tw"] = "other", th = "other", vi = "other", id = "other",
}

function I18n.PluralCategory(code, n)
    code = string.lower(code or FALLBACK)
    local rule = LANGUAGE_RULES[code] or LANGUAGE_RULES[string.match(code, "^(%a+)") or ""] or "one_other"
    return RULES[rule](math.abs(tonumber(n) or 0))
end

local function isPlural(t)
    if t.other == nil then return false end
    for key, value in pairs(t) do
        if not CATEGORIES[key] or type(value) ~= "string" then return false end
    end
    return true
end

local function flatten(source, prefix, out)
    for key, value in pairs(source) do
        local full
        if key == "" then
            full = prefix
        else
            full = prefix and (prefix .. "." .. key) or tostring(key)
        end
        if type(value) == "table" then
            if isPlural(value) then out[full] = value else flatten(value, full, out) end
        elseif type(value) == "string" then
            out[full] = value
        end
    end
    return out
end

function I18n.Add(code, phrases, namespace)
    assert(type(code) == "string" and string.find(code, CODE_PATTERN), "I18n.Add: invalid language code")
    assert(type(namespace) == "string" and string.find(namespace, NS_PATTERN), "I18n.Add: invalid namespace")
    code = string.lower(code)
    local bucket = I18n.phrases[code]
    if not bucket then
        bucket = {}
        I18n.phrases[code] = bucket
    end
    for key, value in pairs(flatten(phrases, namespace, {})) do
        bucket[key] = value
    end
    local name = bucket[namespace .. ".lang.name"] or bucket["p_lib.lang.name"]
    if not I18n.languages[code] then I18n.order[#I18n.order + 1] = code end
    I18n.languages[code] = name or I18n.languages[code] or code
end

function I18n.Has(code, key)
    local bucket = I18n.phrases[string.lower(code)]
    return bucket ~= nil and bucket[key] ~= nil
end

function I18n.Languages()
    local list = {}
    for _, code in ipairs(I18n.order) do
        list[#list + 1] = { code = code, name = I18n.languages[code] }
    end
    table.sort(list, function(a, b)
        if (a.code == FALLBACK) ~= (b.code == FALLBACK) then return a.code == FALLBACK end
        return a.name < b.name
    end)
    return list
end

local function lookup(code, key)
    local bucket = I18n.phrases[code]
    local phrase = bucket and bucket[key]
    if phrase == nil or phrase == "" then return nil end
    return phrase
end

function I18n.ServerLanguage()
    local Config = PLib.Config
    return Config and Config.Get("p_lib.language") or FALLBACK
end

local gameLanguage
local last = {}

function I18n.GetLanguage()
    if not CLIENT then return I18n.ServerLanguage() end
    local override = clientLanguage:GetString()
    local Config = PLib.Config
    local revision = Config and Config.revision or 0
    local game = ""
    if Config and Config.Get("p_lib.useGameLanguage") then
        gameLanguage = gameLanguage or GetConVar("gmod_language")
        game = gameLanguage and gameLanguage:GetString() or ""
    end
    if last.override == override and last.game == game and last.revision == revision then return last.code end
    local code
    if override ~= "" then
        code = string.lower(override)
    elseif game ~= "" then
        code = string.lower(game)
    else
        code = I18n.ServerLanguage()
    end
    last.override, last.game, last.revision, last.code = override, game, revision, code
    return code
end

local function resolve(key, code)
    local phrase = lookup(code, key)
    if phrase then return phrase, code end
    local short = string.match(code, "^(%a+)[%-_]")
    if short then
        phrase = lookup(short, key)
        if phrase then return phrase, short end
    end
    local server = I18n.ServerLanguage()
    phrase = lookup(server, key)
    if phrase then return phrase, server end
    return lookup(FALLBACK, key), FALLBACK
end

function I18n.Raw(namespace, key, args, code)
    local full = namespace .. "." .. key
    code = code or I18n.GetLanguage()
    local phrase, used = resolve(full, code)
    if not phrase then return full end
    if type(phrase) == "table" then
        local n = args and (args.n or args.count) or 0
        phrase = phrase[I18n.PluralCategory(used, n)] or phrase.other
    end
    return phrase
end

function I18n.T(namespace, key, args, code)
    return Util.Format(I18n.Raw(namespace, key, args, code), args)
end

function PLib.L(key, args, code)
    return I18n.T("p_lib", key, args, code)
end
