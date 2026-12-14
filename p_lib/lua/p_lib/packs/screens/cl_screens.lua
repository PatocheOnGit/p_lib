local Screens = PLib.Screens or { list = {} }
PLib.Screens = Screens

local Web, Config, Prefs = PLib.Web, PLib.Config, PLib.Prefs

local HOOK = "PLib.Screens"
local vector_zero, angle_zero = Vector(0, 0, 0), Angle(0, 0, 0)
local count, live = 0, 0

local function worldPlane(entry)
    local ent, spec = entry.ent, entry.spec
    return ent:LocalToWorld(spec.pos or vector_zero), ent:LocalToWorldAngles(spec.ang or angle_zero)
end

local function aim(entry, eye, dir)
    local spec = entry.spec
    local pos, ang = worldPlane(entry)
    local normal = ang:Up()
    if dir:Dot(normal) >= 0 then return nil end
    local hit = util.IntersectRayWithPlane(eye, dir, pos, normal)
    if not hit or hit:DistToSqr(eye) > (spec.reach or 120) ^ 2 then return nil end
    local d = hit - pos
    local x, y = d:Dot(ang:Forward()) / spec.scale, d:Dot(ang:Right()) / spec.scale
    if x < 0 or y < 0 or x >= spec.w or y >= spec.h then return nil end
    return math.floor(x), math.floor(y)
end

local function send(entry, x, y, kind)
    local view = entry.view
    if not view or not view.ready or not IsValid(view.panel) then return end
    view.panel:RunJavascript(string.format("window.__plib&&__plib.pointer(%d,%d,%q);", x, y, kind))
end

-- each screen is a whole Chromium page, only screens near the player keep one
local function open(entry)
    local spec, ent = entry.spec, entry.ent
    local opts = { w = spec.w, h = spec.h, handlers = spec.handlers, state = spec.state, namespaces = spec.namespaces }
    opts.onReady = function(view)
        view:SetPaused(not entry.near)
        if spec.onReady then spec.onReady(view, ent) end
    end
    local view = Web.Open(spec.app, opts)
    entry.view = view
    view.entity = ent
    if view.fallback then return end
    live = live + 1
    if IsValid(view.panel) then
        view.panel:SetPaintedManually(true)
        view.panel:SetMouseInputEnabled(false)
        view.panel:SetKeyboardInputEnabled(false)
    end
end

local function release(entry)
    local view = entry.view
    entry.view, entry.near, entry.farSince, entry.cx, entry.cy = nil, false, nil, nil, nil
    if not view then return end
    if not view.fallback then live = live - 1 end
    view:Close()
    if Screens.focused == entry then Screens.focused = nil end
end

local function think()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    local eye, dir = ply:EyePos(), ply:GetAimVector()
    local maxDistance = Config.Get("p_lib.screensDistance") ^ 2
    local unload = Config.Get("p_lib.screensUnload")
    local now = RealTime()
    local focused
    for ent, entry in pairs(Screens.list) do
        local near = IsValid(ent) and not ent:IsDormant() and ent:GetPos():DistToSqr(eye) <= maxDistance
        if not IsValid(ent) then
            Screens.Detach(ent)
        elseif not entry.view then
            if near and live < Config.Get("p_lib.screensMax") then
                entry.near = true
                open(entry)
            end
        elseif not near and not entry.view.fallback and entry.farSince and now - entry.farSince >= unload then
            release(entry)
        elseif not entry.view.fallback then
            entry.farSince = (not near) and (entry.farSince or now) or nil
            if near ~= entry.near then
                entry.near = near
                entry.view:SetPaused(not near)
            end
            local x, y
            if near then x, y = aim(entry, eye, dir) end
            if x then
                focused = entry
                if x ~= entry.cx or y ~= entry.cy then
                    entry.cx, entry.cy = x, y
                    if now - (entry.moved or 0) > 0.033 then
                        entry.moved = now
                        send(entry, x, y, "move")
                    end
                end
            elseif entry.cx then
                entry.cx, entry.cy = nil, nil
                send(entry, -1, -1, "leave")
            end
        end
    end
    Screens.focused = focused
end

local function draw(depth, skybox)
    if skybox then return end
    local interval = 1 / Config.Get("p_lib.screensFps")
    local now = RealTime()
    for ent, entry in pairs(Screens.list) do
        local view = entry.view
        if IsValid(ent) and entry.near and view and view.ready and IsValid(view.panel) then
            local panel, spec = view.panel, entry.spec
            if now - (entry.updated or 0) >= interval then
                entry.updated = now
                panel:UpdateHTMLTexture()
            end
            local mat = panel:GetHTMLMaterial()
            if mat then
                local pos, ang = worldPlane(entry)
                local tw, th = mat:Width(), mat:Height()
                cam.Start3D2D(pos, ang, spec.scale)
                surface.SetDrawColor(255, 255, 255, 255)
                surface.SetMaterial(mat)
                surface.DrawTexturedRectUV(0, 0, spec.w, spec.h, 0, 0, spec.w / tw, spec.h / th)
                if Screens.focused == entry and entry.cx then
                    surface.SetDrawColor(255, 255, 255, 230)
                    surface.DrawRect(entry.cx - 3, entry.cy - 3, 6, 6)
                    surface.SetDrawColor(0, 0, 0, 200)
                    surface.DrawOutlinedRect(entry.cx - 4, entry.cy - 4, 8, 8)
                end
                cam.End3D2D()
            end
        end
    end
end

local function keyPress(ply, key)
    if key ~= IN_USE or ply ~= LocalPlayer() or not IsFirstTimePredicted() then return end
    local entry = Screens.focused
    if entry and entry.cx then send(entry, entry.cx, entry.cy, "click") end
end

local function enable()
    hook.Add("Think", HOOK, think)
    hook.Add("PostDrawTranslucentRenderables", HOOK, draw)
    hook.Add("KeyPress", HOOK, keyPress)
end

local function disable()
    hook.Remove("Think", HOOK)
    hook.Remove("PostDrawTranslucentRenderables", HOOK)
    hook.Remove("KeyPress", HOOK)
    Screens.focused = nil
end

function Screens.Attach(ent, spec)
    if not IsValid(ent) or Screens.list[ent] then return Screens.list[ent] end
    if Prefs.Get("p_lib_screens_disable") then return nil end
    assert(type(spec) == "table" and type(spec.app) == "string", "Screens.Attach: spec.app required")
    spec.w, spec.h = spec.w or 512, spec.h or 320
    spec.scale = spec.scale or 0.1
    local entry = { ent = ent, spec = spec, near = false }
    Screens.list[ent] = entry
    count = count + 1
    if count == 1 then enable() end
    return entry
end

function Screens.Detach(ent)
    local entry = Screens.list[ent]
    if not entry then return end
    Screens.list[ent] = nil
    release(entry)
    count = count - 1
    if Screens.focused == entry then Screens.focused = nil end
    if count <= 0 then
        count = 0
        disable()
    end
end

function Screens.Count()
    return count
end

function Screens.Live()
    return live
end
