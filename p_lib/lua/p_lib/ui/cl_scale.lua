local UI = PLib.UI
local Prefs = PLib.Prefs

UI.events = UI.events or PLib.Events.New()
UI.sized = UI.sized or PLib.Events.New()

local BASE_HEIGHT = 1080
local MIN_SCALE, MAX_SCALE = 0.75, 2
local MIN_PREF, MAX_PREF = 0.8, 1.25
local floor, abs = math.floor, math.abs

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

UI.Clamp = clamp

function UI.On(event, owner, fn) UI.events:On(event, owner, fn) end
function UI.Off(event, owner) UI.events:Off(event, owner) end
function UI.Emit(event, ...) UI.events:Emit(event, ...) end

function UI.ComputeScale(height, pref)
    return clamp(height / BASE_HEIGHT, MIN_SCALE, MAX_SCALE) * clamp(pref or 1, MIN_PREF, MAX_PREF)
end

UI.scale = UI.ComputeScale(ScrH(), Prefs.Get("p_lib_ui_scale"))

function UI.S(px)
    if px == 0 then return 0 end
    local v = floor(px * UI.scale + 0.5)
    if v == 0 then return px > 0 and 1 or -1 end
    return v
end

function UI.Breakpoint()
    local h = ScrH()
    if h < 900 then return "compact" end
    if h >= 1440 then return "wide" end
    return "normal"
end

function UI.BlurEnabled()
    return Prefs.Get("p_lib_ui_blur") == true
end

function UI.MotionEnabled()
    return Prefs.Get("p_lib_ui_motion") ~= false
end

function UI.Approach(current, target, speed)
    if not UI.MotionEnabled() then return target end
    local step = FrameTime() * speed
    if step >= 1 then return target end
    local value = current + (target - current) * step
    if abs(target - value) < 0.002 then return target end
    return value
end

function UI.Refresh()
    local scale = UI.ComputeScale(ScrH(), Prefs.Get("p_lib_ui_scale"))
    if scale == UI.scale then return end
    UI.scale = scale
    UI.sized:Emit("rescale")
    UI.Emit("ScaleChanged", scale)
end

hook.Add("OnScreenSizeChanged", "PLib.UI.Scale", function()
    UI.Refresh()
    UI.Emit("ScreenChanged", ScrW(), ScrH())
end)
Prefs.OnChanged("p_lib_ui_scale", "PLib.UI.Scale", UI.Refresh)

-- own emitter, one listener per owner so a panel's ScaleChanged handler would replace it
local function rescale(panel)
    local sizes = panel.plibScaled
    if sizes.tall then panel:SetTall(UI.S(sizes.tall)) end
    if sizes.wide then panel:SetWide(UI.S(sizes.wide)) end
end

local function scaled(panel, field, px)
    panel.plibScaled = panel.plibScaled or {}
    panel.plibScaled[field] = px
    UI.sized:On("rescale", panel, rescale)
end

function UI.ScaledTall(panel, px)
    panel:SetTall(UI.S(px))
    scaled(panel, "tall", px)
end

function UI.ScaledWide(panel, px)
    panel:SetWide(UI.S(px))
    scaled(panel, "wide", px)
end
