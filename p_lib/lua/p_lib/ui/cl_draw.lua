local UI = PLib.UI
local Draw = {}
UI.Draw = Draw

local Util, Icons, Shapes = PLib.Util, UI.Icons, UI.Shapes

local surface_SetDrawColor = surface.SetDrawColor
local surface_DrawRect = surface.DrawRect
local surface_SetMaterial = surface.SetMaterial
local surface_DrawTexturedRect = surface.DrawTexturedRect
local surface_DrawTexturedRectRotated = surface.DrawTexturedRectRotated
local surface_SetFont = surface.SetFont
local surface_GetTextSize = surface.GetTextSize
local draw_RoundedBox = draw.RoundedBox
local draw_RoundedBoxEx = draw.RoundedBoxEx
local draw_SimpleText = draw.SimpleText

local WHITE = Color(255, 255, 255)
local ELLIPSIS = "\226\128\166"
local CACHE_LIMIT = 512

local ok, rndx = pcall(PLib.Loader.Run, "p_lib/thirdparty/cl_rndx.lua")
UI.RNDX = ok and type(rndx) == "table" and rndx or nil
if not UI.RNDX then PLib.Log.Debug("RNDX unavailable, rounded shapes use polygons: %s", tostring(rndx)) end

local blurMaterial = Material("pp/blurscreen")
local fitCache, fitCount = {}, 0

function Draw.UsesShaders()
    return UI.RNDX ~= nil and PLib.Config.Get("p_lib.uiShaders") == true
end

local function corners(tl, tr, bl, br)
    local R = UI.RNDX
    local flags = 0
    if tl == false then flags = flags + R.NO_TL end
    if tr == false then flags = flags + R.NO_TR end
    if bl == false then flags = flags + R.NO_BL end
    if br == false then flags = flags + R.NO_BR end
    return flags
end

function Draw.Box(x, y, w, h, color, radius)
    if w <= 0 or h <= 0 or not color or color.a <= 0 then return end
    if radius and radius > 0 then
        if Draw.UsesShaders() then
            UI.RNDX.Draw(radius, x, y, w, h, color)
        else
            draw_RoundedBox(radius, x, y, w, h, color)
        end
        return
    end
    surface_SetDrawColor(color)
    surface_DrawRect(x, y, w, h)
end

function Draw.BoxEx(x, y, w, h, color, radius, tl, tr, bl, br)
    if w <= 0 or h <= 0 or not color or color.a <= 0 then return end
    if Draw.UsesShaders() then
        UI.RNDX.Draw(radius, x, y, w, h, color, corners(tl, tr, bl, br))
    else
        draw_RoundedBoxEx(radius, x, y, w, h, color, tl ~= false, tr ~= false, bl ~= false, br ~= false)
    end
end

function Draw.Outline(x, y, w, h, color, thickness, radius)
    if not color or color.a <= 0 then return end
    thickness = thickness or 1
    if radius and radius > 0 and Draw.UsesShaders() then
        UI.RNDX.DrawOutlined(radius, x, y, w, h, color, thickness)
        return
    end
    if radius and radius > 0 then
        Shapes.Stroke(x, y, w, h, color, thickness, "round", radius)
        return
    end
    surface_SetDrawColor(color)
    surface.DrawOutlinedRect(x, y, w, h, thickness)
end

function Draw.Circle(cx, cy, radius, color)
    if Draw.UsesShaders() then
        UI.RNDX.DrawCircle(cx, cy, radius * 2, color)
        return
    end
    Shapes.Circle(cx, cy, radius, color)
end

function Draw.Shadow(x, y, w, h, radius, spread, intensity, color)
    if not Draw.UsesShaders() then return end
    UI.RNDX.DrawShadows(radius or 0, x, y, w, h, color or UI.Theme.Color("shadow"), spread or 12, intensity or 18)
end

function Draw.Text(text, font, x, y, color, alignX, alignY)
    return draw_SimpleText(text, font, x, y, color, alignX, alignY)
end

function Draw.TextSize(text, font)
    surface_SetFont(font)
    return surface_GetTextSize(text)
end

function Draw.Icon(name, x, y, size, color)
    local material, fallback = Icons.Get(name, size)
    surface_SetMaterial(material)
    surface_SetDrawColor((color and not fallback and Icons.IsGlyph(name)) and color or WHITE)
    surface_DrawTexturedRect(x, y, size, size)
end

function Draw.IconRotated(name, cx, cy, size, angle, color)
    local material, fallback = Icons.Get(name, size)
    surface_SetMaterial(material)
    surface_SetDrawColor((color and not fallback and Icons.IsGlyph(name)) and color or WHITE)
    surface_DrawTexturedRectRotated(cx, cy, size, size, angle)
end

function Draw.Blur(panel, amount, radius)
    if not UI.BlurEnabled() then return end
    if Draw.UsesShaders() then
        local w, h = panel:GetSize()
        local r = radius or 0
        UI.RNDX.DrawBlur(0, 0, w, h, nil, r, r, r, r)
        return
    end
    local x, y = panel:LocalToScreen(0, 0)
    surface_SetDrawColor(255, 255, 255)
    surface_SetMaterial(blurMaterial)
    for i = 1, 3 do
        blurMaterial:SetFloat("$blur", (i / 3) * (amount or 4))
        blurMaterial:Recompute()
        render.UpdateScreenEffectTexture()
        surface_DrawTexturedRect(-x, -y, ScrW(), ScrH())
    end
end

local function remember(key, value)
    if fitCount >= CACHE_LIMIT then fitCache, fitCount = {}, 0 end
    fitCache[key] = value
    fitCount = fitCount + 1
    return value
end

function Draw.Ellipsis(text, font, maxWidth)
    local key = font .. "\0" .. maxWidth .. "\0" .. text
    local cached = fitCache[key]
    if cached then return cached end
    surface_SetFont(font)
    if surface_GetTextSize(text) <= maxWidth then return remember(key, text) end
    local length = Util.Utf8Length(text) or #text
    local lo, hi = 0, length
    while lo < hi do
        local mid = math.ceil((lo + hi) / 2)
        if surface_GetTextSize(Util.Utf8Truncate(text, mid) .. ELLIPSIS) <= maxWidth then lo = mid else hi = mid - 1 end
    end
    return remember(key, Util.Trim(Util.Utf8Truncate(text, lo)) .. ELLIPSIS)
end

function Draw.Wrap(text, font, maxWidth)
    surface_SetFont(font)
    local lines, current = {}, ""
    for paragraph in (text .. "\n"):gmatch("([^\n]*)\n") do
        for word in paragraph:gmatch("%S+") do
            local candidate = current == "" and word or (current .. " " .. word)
            if surface_GetTextSize(candidate) <= maxWidth or current == "" then
                current = candidate
            else
                lines[#lines + 1] = current
                current = word
            end
        end
        lines[#lines + 1] = current
        current = ""
    end
    return lines
end
