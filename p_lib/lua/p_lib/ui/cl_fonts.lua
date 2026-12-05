local UI = PLib.UI
local Fonts = { cache = {} }
UI.Fonts = Fonts

local WEIGHTS = { regular = 400, medium = 500, semibold = 600, bold = 700 }

function Fonts.NeedsFallback(theme, language)
    local short = string.match(language or PLib.I18n.GetLanguage(), "^(%a+)") or ""
    for _, code in ipairs(PLib.Config.Get("p_lib.fontFallbackLanguages")) do
        if code == short then return true end
    end
    return theme.fontFile ~= nil and not file.Exists(theme.fontFile, "GAME")
end

function Fonts.Family(weight)
    local theme = UI.Theme.Get()
    if Fonts.NeedsFallback(theme) then return theme.fallbackFont end
    return theme.fonts[weight] or theme.fonts.regular
end

local function create(name, px, weight)
    surface.CreateFont(name, {
        font = Fonts.Family(weight),
        size = UI.S(px),
        weight = WEIGHTS[weight] or 400,
        antialias = true,
        extended = true,
    })
end

function Fonts.Get(size, weight)
    weight = weight or "regular"
    local px = type(size) == "number" and size or UI.Theme.Get().fontSizes[size or "md"] or 18
    local key = px .. "." .. weight
    local name = Fonts.cache[key]
    if name then return name end
    name = "PLib." .. key
    create(name, px, weight)
    Fonts.cache[key] = name
    return name
end

function Fonts.Rebuild()
    for key, name in pairs(Fonts.cache) do
        local px, weight = string.match(key, "^(%d+)%.(%a+)$")
        create(name, tonumber(px), weight)
    end
end

UI.On("ScaleChanged", "PLib.UI.Fonts", Fonts.Rebuild)
UI.On("ThemeChanged", "PLib.UI.Fonts", Fonts.Rebuild)
PLib.Config.OnChanged("p_lib.fontFallbackLanguages", "PLib.UI.Fonts", Fonts.Rebuild)
cvars.AddChangeCallback("p_lib_language", Fonts.Rebuild, "PLib.UI.Fonts")
hook.Add("PLib.Config.OnFullSnapshot", "PLib.UI.Fonts", Fonts.Rebuild)
