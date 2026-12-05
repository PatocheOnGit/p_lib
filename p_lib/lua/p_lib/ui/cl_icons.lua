local UI = PLib.UI
local Icons = { cache = {}, custom = {} }
UI.Icons = Icons

local manifest = UI.IconManifest
local PROBE = "materials/p_lib/icons/16/info.png"
local MISSING = "icon16/help.png"

local FALLBACK = {
    info = "icon16/information.png", success = "icon16/accept.png", warning = "icon16/error.png",
    error = "icon16/exclamation.png", question = "icon16/help.png", settings = "icon16/cog.png",
    user = "icon16/user.png", users = "icon16/group.png", lock = "icon16/lock.png", unlock = "icon16/lock_open.png",
    star = "icon16/star.png", teleport = "icon16/world_go.png", eye = "icon16/eye.png",
    freeze = "icon16/weather_snow.png", heart = "icon16/heart.png", armor = "icon16/shield.png",
    money = "icon16/money.png", car = "icon16/car.png", document = "icon16/page_white_text.png",
    trash = "icon16/bin.png", edit = "icon16/pencil.png", copy = "icon16/page_copy.png",
    megaphone = "icon16/sound.png", block = "icon16/cancel.png", clock = "icon16/clock.png",
    bell = "icon16/bell.png", weapon = "icon16/gun.png", medkit = "icon16/heart_add.png",
    briefcase = "icon16/briefcase.png", ticket = "icon16/tag_blue.png", shield = "icon16/shield.png",
    refund = "icon16/money_add.png", chat = "icon16/comments.png", zone = "icon16/building.png",
    stats = "icon16/chart_bar.png", palette = "icon16/palette.png", mute = "icon16/sound_mute.png",
    fuel = "icon16/drink.png", wrench = "icon16/wrench.png", skull = "icon16/bomb.png", eject = "icon16/door_out.png",
    camera = "icon16/camera.png",
    close = "icon16/cross.png", minimize = "icon16/arrow_down.png", chevron_down = "icon16/bullet_arrow_down.png",
    chevron_up = "icon16/bullet_arrow_up.png", chevron_right = "icon16/bullet_arrow_right.png",
    chevron_left = "icon16/bullet_arrow_left.png", check = "icon16/tick.png", plus = "icon16/add.png",
    minus = "icon16/delete.png", search = "icon16/magnifier.png", refresh = "icon16/arrow_refresh.png",
    menu = "icon16/application_view_list.png", more = "icon16/bullet_black.png",
    arrow_left = "icon16/arrow_left.png", arrow_right = "icon16/arrow_right.png", external = "icon16/world_link.png",
}

local mounted

function Icons.ContentMounted()
    if mounted == nil then mounted = file.Exists(PROBE, "GAME") end
    return mounted
end

function Icons.PickSize(px)
    local sizes = manifest.sizes
    for i = 1, #sizes do
        if sizes[i] >= px then return sizes[i] end
    end
    return sizes[#sizes]
end

function Icons.Register(name, path, glyph, fallback)
    assert(type(name) == "string" and type(path) == "string", "Icons.Register(name, path, glyph, fallback)")
    Icons.custom[name] = { path = path, glyph = glyph == true, fallback = fallback }
    for key in pairs(Icons.cache) do
        if string.sub(key, 1, #name + 1) == name .. "@" then Icons.cache[key] = nil end
    end
end

local function load(name, size)
    local custom = Icons.custom[name]
    if custom then
        local mat = Material(string.gsub(custom.path, "{size}", tostring(size)), "smooth mips")
        if not mat:IsError() then return mat, false end
        if custom.fallback then return Material(custom.fallback, "smooth"), true end
    end
    if manifest.icons[name] and Icons.ContentMounted() then
        local mat = Material("p_lib/icons/" .. size .. "/" .. name .. ".png", "smooth mips")
        if not mat:IsError() then return mat, false end
    end
    return Material(FALLBACK[name] or MISSING, "smooth"), true
end

function Icons.Get(name, px)
    local size = Icons.PickSize(px or 16)
    local key = name .. "@" .. size
    local entry = Icons.cache[key]
    if not entry then
        local mat, fallback = load(name, size)
        entry = { mat, fallback }
        Icons.cache[key] = entry
    end
    return entry[1], entry[2]
end

function Icons.IsGlyph(name)
    local custom = Icons.custom[name]
    if custom then return custom.glyph end
    return manifest.icons[name] == "glyph"
end

function Icons.Has(name)
    return Icons.custom[name] ~= nil or manifest.icons[name] ~= nil
end

function Icons.List()
    local names = {}
    for name in pairs(manifest.icons) do names[#names + 1] = name end
    for name in pairs(Icons.custom) do
        if not manifest.icons[name] then names[#names + 1] = name end
    end
    table.sort(names)
    return names
end
