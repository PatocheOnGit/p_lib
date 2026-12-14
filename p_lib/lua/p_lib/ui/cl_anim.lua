local UI = PLib.UI
local Anim = { list = {} }
UI.Anim = Anim

local Math = PLib.Math
local HOOK = "PLib.UI.Anim"

local function key(target, field)
    return tostring(target) .. "|" .. field
end

local function step()
    local now = RealTime()
    local finished
    for id, a in pairs(Anim.list) do
        local valid = type(a.target) ~= "Panel" or IsValid(a.target)
        if not valid then
            Anim.list[id] = nil
        else
            local t = a.duration > 0 and (now - a.started) / a.duration or 1
            if t >= 1 then
                a.target[a.field] = a.to
                Anim.list[id] = nil
                if a.onDone then
                    finished = finished or {}
                    finished[#finished + 1] = a
                end
            else
                a.target[a.field] = Math.Tween(t, a.from, a.to, a.easing)
            end
        end
    end
    -- callbacks often start the next animation, adding keys while pairs() runs breaks next()
    for _, a in ipairs(finished or {}) do PLib.Util.Protect("animation callback", a.onDone, a.target) end
    if next(Anim.list) == nil then hook.Remove("Think", HOOK) end
end

function Anim.To(target, field, to, duration, easing, onDone)
    local from = target[field] or 0
    if not UI.MotionEnabled() or duration <= 0 or from == to then
        target[field] = to
        Anim.list[key(target, field)] = nil
        if onDone then onDone(target) end
        return
    end
    Anim.list[key(target, field)] = { target = target, field = field, from = from, to = to, duration = duration, easing = easing or "easeOut", started = RealTime(), onDone = onDone }
    hook.Add("Think", HOOK, step)
end

function Anim.Stop(target, field)
    Anim.list[key(target, field)] = nil
end

function Anim.IsRunning(target, field)
    return Anim.list[key(target, field)] ~= nil
end

function Anim.Count()
    local n = 0
    for _ in pairs(Anim.list) do n = n + 1 end
    return n
end
