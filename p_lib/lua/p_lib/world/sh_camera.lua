local Camera = {}
PLib.Camera = Camera

local Trace, Vec, Math = PLib.Trace, PLib.Vec, PLib.Math
local up = Vector(0, 0, 1)

function Camera.FindShot(target, opts)
    opts = opts or {}
    local distance, height = opts.distance or 220, opts.height or 72
    local tries, filter = opts.tries or 12, opts.filter
    local minHeight = opts.minHeight or 48
    local startYaw = opts.yaw or 0
    local focus = target + up * (opts.focusHeight or 40)
    for i = 0, tries - 1 do
        local yaw = math.rad(startYaw + i * 360 / tries)
        local pos = Vector(target.x + math.cos(yaw) * distance, target.y + math.sin(yaw) * distance, target.z + height)
        local ground = Trace.Ground(pos, height + 512, filter)
        if ground and pos.z - ground.z < minHeight then pos.z = ground.z + minHeight end
        local hit = Trace.Line(focus, pos, filter, MASK_SOLID)
        if not hit.Hit and Trace.IsFree(pos, Vector(-8, -8, -8), Vector(8, 8, 8), filter) then return pos end
    end
    return nil
end

function Camera.OrbitPoints(center, radius, height, count)
    local points = {}
    for i = 0, count do
        local a = i / count * 2 * math.pi
        points[#points + 1] = Vector(center.x + math.cos(a) * radius, center.y + math.sin(a) * radius, center.z + height)
    end
    return points
end

if SERVER then return end

local active

local function lookAngles(from, target)
    local dir = target - from
    return dir:Angle()
end

local function calcView(_, origin, angles, fov)
    local shot = active
    if not shot then return end
    local t = (CurTime() - shot.started) / shot.duration
    if t >= 1 then
        Camera.Stop()
        return
    end
    local eased = Math.Tween(t, 0, 1, shot.ease)
    local pos = shot.path:At(eased * shot.path:Length(), shot.scratch)
    local view = { origin = Vector(pos.x, pos.y, pos.z), fov = shot.fov or fov, drawviewer = true }
    local target = shot.target
    if target ~= nil and type(target) ~= "Vector" then
        target = IsValid(target) and target:WorldSpaceCenter() or nil
    end
    view.angles = target and lookAngles(view.origin, target) or (shot.angles or angles)
    return view
end

function Camera.Play(spec)
    assert(spec.points and #spec.points >= 2, "Camera.Play: at least 2 points")
    Camera.Stop(true)
    active = {
        path = Vec.Path(spec.points),
        duration = spec.duration or 5,
        started = CurTime(),
        ease = spec.ease or "easeInOut",
        target = spec.target,
        angles = spec.angles,
        fov = spec.fov,
        onDone = spec.onDone,
        hideHUD = spec.hideHUD ~= false,
        scratch = Vector(0, 0, 0),
    }
    hook.Add("CalcView", "PLib.Camera", calcView)
    if active.hideHUD then
        hook.Add("HUDShouldDraw", "PLib.Camera", function(name)
            if name ~= "CHudGMod" then return false end
        end)
    end
    return true
end

function Camera.Stop(silent)
    local shot = active
    active = nil
    hook.Remove("CalcView", "PLib.Camera")
    hook.Remove("HUDShouldDraw", "PLib.Camera")
    if shot and shot.onDone and not silent then PLib.Util.Protect("camera callback", shot.onDone) end
end

function Camera.IsPlaying()
    return active ~= nil
end

function Camera.Orbit(target, opts)
    opts = opts or {}
    local center = type(target) == "Vector" and target or target:GetPos()
    return Camera.Play({
        points = Camera.OrbitPoints(center, opts.radius or 200, opts.height or 80, opts.segments or 8),
        duration = opts.duration or 6,
        target = target,
        ease = opts.ease or "linear",
        onDone = opts.onDone,
    })
end

function Camera.Shake(amplitude, frequency, duration, radius)
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    util.ScreenShake(ply:GetPos(), amplitude or 5, frequency or 40, duration or 0.5, radius or 512)
end
