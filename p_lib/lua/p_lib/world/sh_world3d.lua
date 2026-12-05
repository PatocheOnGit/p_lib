local W = { labels = {}, markers = {} }
PLib.World3D = W

local atan2, deg, min, max = math.atan2, math.deg, math.min, math.max

function W.EdgePoint(x, y, visible, w, h, margin)
    margin = margin or 0
    local cx, cy = w / 2, h / 2
    local onScreen = visible and x >= margin and x <= w - margin and y >= margin and y <= h - margin
    if onScreen then return x, y, nil, true end
    local dx, dy = x - cx, y - cy
    if not visible then dx, dy = -dx, -dy end
    if dx == 0 and dy == 0 then dy = 1 end
    local halfW, halfH = cx - margin, cy - margin
    local scale = min(math.abs(dx) > 0 and halfW / math.abs(dx) or math.huge, math.abs(dy) > 0 and halfH / math.abs(dy) or math.huge)
    local ex, ey = cx + dx * scale, cy + dy * scale
    return max(margin, min(w - margin, ex)), max(margin, min(h - margin, ey)), deg(atan2(dy, dx)), false
end

function W.FadeAlpha(distance, maxDistance, fadeStart)
    fadeStart = fadeStart or maxDistance * 0.75
    if distance >= maxDistance then return 0 end
    if distance <= fadeStart then return 255 end
    return math.floor(255 * (1 - (distance - fadeStart) / (maxDistance - fadeStart)))
end

if SERVER then return end

local FONT = "PLib.World3D.Label"
local FONT_SMALL = "PLib.World3D.Marker"
local fontsReady = false

local function ensureFonts()
    if fontsReady then return end
    fontsReady = true
    surface.CreateFont(FONT, { font = "Tahoma", size = 64, weight = 800, antialias = true, extended = true })
    surface.CreateFont(FONT_SMALL, { font = "Tahoma", size = math.max(14, math.floor(ScrH() / 60)), weight = 700, antialias = true, extended = true })
end

hook.Add("OnScreenSizeChanged", "PLib.World3D", function() fontsReady = false end)

local function positionOf(spec, out)
    if spec.ent then
        if not IsValid(spec.ent) then return nil end
        local p = spec.ent:GetPos()
        local o = spec.offset
        out:SetUnpacked(p.x + (o and o.x or 0), p.y + (o and o.y or 0), p.z + (o and o.z or 0))
        return out
    end
    return spec.pos
end

local function textOf(spec)
    if type(spec.text) == "function" then return spec.text() end
    return spec.text
end

local scratch = Vector(0, 0, 0)
local white = Color(255, 255, 255)
local shade = Color(0, 0, 0, 160)

local function drawLabels()
    ensureFonts()
    local eye = EyePos()
    local yaw = EyeAngles().y
    for id, spec in pairs(W.labels) do
        local pos = positionOf(spec, scratch)
        if not pos then
            W.labels[id] = nil
        else
            local distance = eye:Distance(pos)
            local alpha = W.FadeAlpha(distance, spec.maxDistance or 1024)
            if alpha > 0 and (not spec.occlude or PLib.Trace.LineOfSight(eye, pos, LocalPlayer())) then
                local text = textOf(spec) or ""
                local color = spec.color or white
                cam.Start3D2D(pos, Angle(0, yaw - 90, 90), spec.scale or 0.08)
                surface.SetFont(FONT)
                local tw, th = surface.GetTextSize(text)
                shade.a = math.floor(160 * alpha / 255)
                surface.SetDrawColor(shade)
                surface.DrawRect(-tw / 2 - 16, -th - 8, tw + 32, th + 16)
                surface.SetTextColor(color.r, color.g, color.b, alpha)
                surface.SetTextPos(-tw / 2, -th)
                surface.DrawText(text)
                cam.End3D2D()
            end
        end
    end
end

local arrow = { { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 0, y = 0 } }

local function drawMarkers()
    ensureFonts()
    local w, h = ScrW(), ScrH()
    local margin = math.floor(h * 0.05)
    local eye = EyePos()
    for id, spec in pairs(W.markers) do
        local pos = positionOf(spec, scratch)
        if not pos then
            W.markers[id] = nil
        else
            local distance = eye:Distance(pos)
            if not spec.maxDistance or distance <= spec.maxDistance then
                local screen = pos:ToScreen()
                local x, y, angle, onScreen = W.EdgePoint(screen.x, screen.y, screen.visible, w, h, margin)
                local color = spec.color or white
                local size = math.floor(h / 90)
                if onScreen then
                    draw.RoundedBox(size, x - size, y - size, size * 2, size * 2, color)
                    local text = (spec.label or "") .. "  " .. math.floor(distance / 52.49) .. " m"
                    draw.SimpleTextOutlined(text, FONT_SMALL, x, y - size * 1.5, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 1, shade)
                elseif spec.arrow ~= false then
                    local r = math.rad(angle)
                    local c, s = math.cos(r), math.sin(r)
                    local len = size * 2
                    arrow[1].x, arrow[1].y = x + c * len, y + s * len
                    arrow[2].x, arrow[2].y = x - s * size - c * size, y + c * size - s * size
                    arrow[3].x, arrow[3].y = x + s * size - c * size, y - c * size - s * size
                    draw.NoTexture()
                    surface.SetDrawColor(color)
                    surface.DrawPoly(arrow)
                end
            end
        end
    end
end

local function refresh()
    if next(W.labels) then hook.Add("PostDrawTranslucentRenderables", "PLib.World3D", function(depth, sky)
        if depth or sky then return end
        drawLabels()
    end) else hook.Remove("PostDrawTranslucentRenderables", "PLib.World3D") end
    if next(W.markers) then hook.Add("HUDPaint", "PLib.World3D", drawMarkers) else hook.Remove("HUDPaint", "PLib.World3D") end
end

function W.Label(id, spec)
    W.labels[id] = spec
    refresh()
end

function W.RemoveLabel(id)
    W.labels[id] = nil
    refresh()
end

function W.Marker(id, spec)
    W.markers[id] = spec
    refresh()
end

function W.RemoveMarker(id)
    W.markers[id] = nil
    refresh()
end
