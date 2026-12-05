local C = {}
PLib.Color = C

local floor, min, max, abs, pow, sqrt, atan2, cos, sin, rad, deg = math.floor, math.min, math.max, math.abs, math.pow, math.sqrt, math.atan2, math.cos, math.sin, math.rad, math.deg

local function clamp01(v)
    if v < 0 then return 0 end
    if v > 1 then return 1 end
    return v
end

local function byte255(v)
    return floor(clamp01(v) * 255 + 0.5)
end

local function make(r, g, b, a, out)
    if out then
        out.r, out.g, out.b, out.a = r, g, b, a or 255
        return out
    end
    return Color(r, g, b, a or 255)
end

function C.Hex(text)
    if type(text) ~= "string" then return nil end
    local hex = string.match(text, "^#?(%x+)$")
    if not hex then return nil end
    if #hex == 3 or #hex == 4 then
        hex = string.gsub(hex, "%x", "%0%0")
    end
    if #hex ~= 6 and #hex ~= 8 then return nil end
    local r, g, b = tonumber(string.sub(hex, 1, 2), 16), tonumber(string.sub(hex, 3, 4), 16), tonumber(string.sub(hex, 5, 6), 16)
    local a = #hex == 8 and tonumber(string.sub(hex, 7, 8), 16) or 255
    return make(r, g, b, a)
end

function C.ToHex(color, withAlpha)
    local text = string.format("#%02X%02X%02X", color.r, color.g, color.b)
    if withAlpha then text = text .. string.format("%02X", color.a or 255) end
    return text
end

function C.ToHSV(color)
    local r, g, b = color.r / 255, color.g / 255, color.b / 255
    local hi, lo = max(r, g, b), min(r, g, b)
    local d = hi - lo
    local h = 0
    if d > 0 then
        if hi == r then
            h = ((g - b) / d) % 6
        elseif hi == g then
            h = (b - r) / d + 2
        else
            h = (r - g) / d + 4
        end
        h = h * 60
    end
    local s = hi == 0 and 0 or d / hi
    return h, s, hi
end

function C.FromHSV(h, s, v, a, out)
    h = (h % 360) / 60
    local c = v * s
    local x = c * (1 - abs(h % 2 - 1))
    local m = v - c
    local r, g, b
    if h < 1 then r, g, b = c, x, 0
    elseif h < 2 then r, g, b = x, c, 0
    elseif h < 3 then r, g, b = 0, c, x
    elseif h < 4 then r, g, b = 0, x, c
    elseif h < 5 then r, g, b = x, 0, c
    else r, g, b = c, 0, x end
    return make(byte255(r + m), byte255(g + m), byte255(b + m), a, out)
end

function C.ToHSL(color)
    local r, g, b = color.r / 255, color.g / 255, color.b / 255
    local hi, lo = max(r, g, b), min(r, g, b)
    local l = (hi + lo) / 2
    local d = hi - lo
    if d == 0 then return 0, 0, l end
    local s = d / (1 - abs(2 * l - 1))
    local h
    if hi == r then
        h = ((g - b) / d) % 6
    elseif hi == g then
        h = (b - r) / d + 2
    else
        h = (r - g) / d + 4
    end
    return h * 60, s, l
end

function C.FromHSL(h, s, l, a, out)
    local c = (1 - abs(2 * l - 1)) * s
    local hp = (h % 360) / 60
    local x = c * (1 - abs(hp % 2 - 1))
    local r, g, b
    if hp < 1 then r, g, b = c, x, 0
    elseif hp < 2 then r, g, b = x, c, 0
    elseif hp < 3 then r, g, b = 0, c, x
    elseif hp < 4 then r, g, b = 0, x, c
    elseif hp < 5 then r, g, b = x, 0, c
    else r, g, b = c, 0, x end
    local m = l - c / 2
    return make(byte255(r + m), byte255(g + m), byte255(b + m), a, out)
end

local function toLinear(c)
    c = c / 255
    if c <= 0.04045 then return c / 12.92 end
    return pow((c + 0.055) / 1.055, 2.4)
end

local function fromLinear(c)
    if c <= 0.0031308 then return 12.92 * c end
    return 1.055 * pow(c, 1 / 2.4) - 0.055
end

C.ToLinear, C.FromLinear = toLinear, fromLinear

local function cbrt(x)
    if x < 0 then return -pow(-x, 1 / 3) end
    return pow(x, 1 / 3)
end

function C.ToOKLab(color)
    local r, g, b = toLinear(color.r), toLinear(color.g), toLinear(color.b)
    local l = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
    local m = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
    local s = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
    return 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
        1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
        0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
end

function C.FromOKLab(L, A, B, alpha, out)
    local l = L + 0.3963377774 * A + 0.2158037573 * B
    local m = L - 0.1055613458 * A - 0.0638541728 * B
    local s = L - 0.0894841775 * A - 1.2914855480 * B
    l, m, s = l * l * l, m * m * m, s * s * s
    local r = 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s
    local g = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s
    local b = -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
    return make(byte255(fromLinear(clamp01(r))), byte255(fromLinear(clamp01(g))), byte255(fromLinear(clamp01(b))), alpha, out)
end

function C.ToOKLCH(color)
    local L, A, B = C.ToOKLab(color)
    local h = deg(atan2(B, A)) % 360
    return L, sqrt(A * A + B * B), h
end

function C.FromOKLCH(L, chroma, h, alpha, out)
    local hr = rad(h)
    return C.FromOKLab(L, chroma * cos(hr), chroma * sin(hr), alpha, out)
end

function C.Mix(a, b, t, out)
    local l1, a1, b1 = C.ToOKLab(a)
    local l2, a2, b2 = C.ToOKLab(b)
    local alpha = (a.a or 255) + ((b.a or 255) - (a.a or 255)) * t
    return C.FromOKLab(l1 + (l2 - l1) * t, a1 + (a2 - a1) * t, b1 + (b2 - b1) * t, floor(alpha + 0.5), out)
end

function C.Lerp(t, from, to, out)
    out = out or Color(0, 0, 0)
    out.r = from.r + (to.r - from.r) * t
    out.g = from.g + (to.g - from.g) * t
    out.b = from.b + (to.b - from.b) * t
    out.a = (from.a or 255) + ((to.a or 255) - (from.a or 255)) * t
    return out
end

function C.WithAlpha(color, alpha, out)
    return make(color.r, color.g, color.b, alpha, out)
end

function C.Lighten(color, amount, out)
    local L, A, B = C.ToOKLab(color)
    return C.FromOKLab(clamp01(L + amount), A, B, color.a, out)
end

function C.Darken(color, amount, out)
    return C.Lighten(color, -amount, out)
end

function C.Luminance(color)
    return 0.2126 * toLinear(color.r) + 0.7152 * toLinear(color.g) + 0.0722 * toLinear(color.b)
end

function C.Contrast(a, b)
    local la, lb = C.Luminance(a), C.Luminance(b)
    if la < lb then la, lb = lb, la end
    return (la + 0.05) / (lb + 0.05)
end

function C.ReadableOn(background, light, dark)
    light = light or Color(255, 255, 255)
    dark = dark or Color(17, 17, 17)
    if C.Contrast(background, light) >= C.Contrast(background, dark) then return light end
    return dark
end

function C.Equal(a, b)
    return a.r == b.r and a.g == b.g and a.b == b.b and (a.a or 255) == (b.a or 255)
end

local function tone(L, chroma, h, alpha)
    return C.FromOKLCH(clamp01(L), chroma, h, alpha)
end

function C.Palette(accent, mode)
    local light = mode == "light"
    local L, chroma, h = C.ToOKLCH(accent)
    local neutral = min(chroma * 0.15, 0.025)
    local primaryL = light and max(0.45, min(L, 0.6)) or max(0.58, min(L, 0.74))
    local p = {}
    if light then
        p.bg = tone(0.97, neutral * 0.5, h, 246)
        p.surface = tone(0.93, neutral, h)
        p.surfaceHover = tone(0.89, neutral, h)
        p.surfaceActive = tone(0.85, neutral, h)
        p.header = tone(0.95, neutral, h, 250)
        p.text = tone(0.22, neutral, h)
        p.textMuted = tone(0.46, neutral, h)
        p.border = Color(0, 0, 0, 28)
        p.overlay = tone(0.2, neutral, h, 120)
    else
        p.bg = tone(0.19, neutral, h, 242)
        p.surface = tone(0.24, neutral, h)
        p.surfaceHover = tone(0.28, neutral, h)
        p.surfaceActive = tone(0.32, neutral, h)
        p.header = tone(0.22, neutral, h, 250)
        p.text = tone(0.95, neutral * 0.5, h)
        p.textMuted = tone(0.73, neutral, h)
        p.border = Color(255, 255, 255, 22)
        p.overlay = tone(0.1, neutral, h, 170)
    end
    local step = light and -0.06 or 0.06
    p.primary = tone(primaryL, chroma, h)
    p.primaryHover = tone(primaryL + step, chroma, h)
    p.primaryActive = tone(primaryL - step, chroma, h)
    p.focus = p.primaryHover
    p.textOnPrimary = C.ReadableOn(p.primary)
    local statusL = light and 0.52 or 0.68
    for name, hue in pairs({ success = 150, warning = 75, danger = 25, info = 245 }) do
        p[name] = tone(statusL, 0.16, hue)
        p[name .. "Hover"] = tone(statusL + step, 0.16, hue)
    end
    p.transparent = Color(0, 0, 0, 0)
    return p
end
