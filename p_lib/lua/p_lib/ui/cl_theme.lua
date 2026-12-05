local UI = PLib.UI
local Theme = { themes = {}, defs = {}, order = {} }
UI.Theme = Theme

local Palette = PLib.Color

Theme.COLORS = {
    "bg", "surface", "surfaceHover", "surfaceActive", "header", "transparent",
    "primary", "primaryHover", "primaryActive", "success", "successHover", "warning", "warningHover",
    "danger", "dangerHover", "info", "infoHover", "text", "textMuted", "textOnAccent", "border", "focus", "overlay", "shadow",
}

local SAIRA = {
    fonts = {
        regular = "Saira SemiCondensed",
        medium = "Saira SemiCondensed Medium",
        semibold = "Saira SemiCondensed SemiBold",
        bold = "Saira SemiCondensed",
    },
    fontFile = "resource/fonts/sairasemicondensed-regular.ttf",
    fallbackFont = "Tahoma",
    fontSizes = { xs = 14, sm = 16, md = 18, lg = 22, xl = 28, xxl = 36 },
}

local active

local function copy(t)
    local out = {}
    for k, v in pairs(t) do out[k] = type(v) == "table" and copy(v) or v end
    return out
end

local function fromAccent(accent, mode)
    local p = Palette.Palette(accent, mode)
    p.textOnAccent = p.textOnPrimary
    p.textOnPrimary = nil
    p.shadow = Color(0, 0, 0, mode == "light" and 50 or 90)
    return p
end

local function resolve(id, seen)
    seen = seen or {}
    assert(not seen[id], "Theme: inheritance cycle at " .. tostring(id))
    seen[id] = true
    local def = Theme.defs[id]
    if not def then return nil end
    local out = def.base and resolve(def.base, seen) or {
        colors = {},
        fonts = copy(SAIRA.fonts),
        fontFile = SAIRA.fontFile,
        fallbackFont = SAIRA.fallbackFont,
        fontSizes = copy(SAIRA.fontSizes),
        radius = 6,
        space = { 4, 8, 12, 16, 24 },
    }
    out = copy(out)
    if def.accent then
        for name, color in pairs(fromAccent(def.accent(), def.mode or "dark")) do out.colors[name] = color end
    end
    for key, value in pairs(def) do
        if key == "colors" or key == "fonts" or key == "fontSizes" then
            for k, v in pairs(value) do out[key][k] = v end
        elseif key ~= "base" and key ~= "accent" and key ~= "mode" then
            out[key] = value
        end
    end
    out.id = id
    return out
end

function Theme.Validate(theme)
    for _, name in ipairs(Theme.COLORS) do
        local c = theme.colors[name]
        if type(c) ~= "table" or type(c.r) ~= "number" then return false, "color " .. name .. " missing" end
    end
    if type(theme.radius) ~= "number" then return false, "radius missing" end
    return true
end

function Theme.Register(id, def)
    assert(type(id) == "string" and string.find(id, "^[%w_]+$"), "Theme.Register: invalid id")
    def = def or {}
    if type(def.accent) == "table" then
        local color = def.accent
        def.accent = function() return color end
    end
    Theme.defs[id] = def
    local built = resolve(id)
    local ok, err = Theme.Validate(built)
    if not ok then
        Theme.defs[id] = nil
        PLib.Log.Warn("theme %s rejected: %s", id, err)
        return false, err
    end
    if not Theme.themes[id] then Theme.order[#Theme.order + 1] = id end
    Theme.themes[id] = built
    Theme.Refresh(true)
    return true
end

function Theme.Rebuild()
    for _, id in ipairs(Theme.order) do Theme.themes[id] = resolve(id) end
    Theme.Refresh(true)
end

function Theme.Choice()
    local wanted = PLib.Config.Get("p_lib.uiThemeChoice") and PLib.Prefs.Get("p_lib_ui_theme") or ""
    if wanted ~= "" and Theme.themes[wanted] then return wanted end
    local default = PLib.Config.Get("p_lib.uiTheme")
    if Theme.themes[default] then return default end
    return "dark"
end

function Theme.Refresh(force)
    local chosen = Theme.themes[Theme.Choice()] or Theme.themes.dark
    if chosen == active and not force then return end
    local changed = chosen ~= active or force
    active = chosen
    if changed then UI.Emit("ThemeChanged", active.id) end
end

function Theme.Get()
    return active
end

function Theme.Color(name)
    return active.colors[name] or active.colors.text
end

function Theme.List()
    local list = {}
    for _, id in ipairs(Theme.order) do list[#list + 1] = id end
    return list
end

function UI.LerpColor(t, from, to, out)
    return Palette.Lerp(t, from, to, out)
end

function UI.WithAlpha(color, alpha, out)
    return Palette.WithAlpha(color, alpha, out)
end

local function accent() return PLib.Config.Get("p_lib.uiAccent") end

Theme.Register("dark", { accent = accent, mode = "dark" })
Theme.Register("light", { accent = accent, mode = "light" })
Theme.Register("contrast", {
    base = "dark",
    colors = {
        bg = Color(0, 0, 0, 250),
        surface = Color(20, 20, 20),
        surfaceHover = Color(45, 45, 45),
        surfaceActive = Color(70, 70, 70),
        header = Color(10, 10, 10, 255),
        text = Color(255, 255, 255),
        textMuted = Color(220, 220, 220),
        border = Color(255, 255, 255, 120),
        focus = Color(255, 220, 0),
    },
})

PLib.Config.OnChanged("p_lib.uiAccent", "PLib.UI.Theme", Theme.Rebuild)
PLib.Config.OnChanged("p_lib.uiTheme", "PLib.UI.Theme", function() Theme.Refresh() end)
PLib.Config.OnChanged("p_lib.uiThemeChoice", "PLib.UI.Theme", function() Theme.Refresh() end)
PLib.Prefs.OnChanged("p_lib_ui_theme", "PLib.UI.Theme", function() Theme.Refresh() end)
