local Input = { actions = {}, down = setmetatable({}, { __mode = "k" }), holds = setmetatable({}, { __mode = "k" }), events = PLib.Events.New() }
PLib.Input = Input

local Net, Prefs, Util = PLib.Net, PLib.Prefs, PLib.Util
local MAX_BUTTON = 512
local HOLD_TIMER = "PLib.Input.Holds"

Net.Register("p_lib.hold", {
    dir = "toClient",
    fields = { { "state", "u8" }, { "duration", "float" }, { "ns", "str", { max = 32, pattern = "^[%a][%w_]*$" } }, { "label", "str", 96 } },
})

Input.HOLD_START, Input.HOLD_CANCEL, Input.HOLD_DONE = 1, 2, 3

local function convarFor(fullId)
    local ns, name = PLib.Config.Split(fullId)
    assert(ns, "Input.Action: id must be namespace.name")
    local prefix = ns
    local ctx = PLib.Get(ns)
    if ctx then prefix = ctx.prefix elseif ns == "p_lib" then prefix = "p_lib" end
    return prefix .. "_key_" .. string.gsub(name, "%.", "_")
end

function Input.Action(fullId, def)
    assert(type(def.default) == "number" and def.default >= 0 and def.default <= MAX_BUTTON, "Input.Action: default key code required")
    local convar = convarFor(fullId)
    Prefs.Define(convar, { type = "int", default = def.default, min = 0, max = MAX_BUTTON, userinfo = true, category = "controls", widget = "key", label = def.label, help = def.help or ("key for " .. fullId) })
    Input.actions[fullId] = { id = fullId, convar = convar, default = def.default, label = def.label }
    return Input.actions[fullId]
end

function Input.KeyFor(ply, id)
    local action = Input.actions[id]
    if not action then return nil end
    if SERVER then return math.floor(ply:GetInfoNum(action.convar, action.default)) end
    return Prefs.Get(action.convar)
end

function Input.IsDown(ply, id)
    local set = Input.down[ply]
    return set ~= nil and set[id] ~= nil
end

function Input.On(event, owner, fn)
    Input.events:On(event, owner, fn)
end

local function handle(ply, button, pressed)
    if CLIENT and (ply ~= LocalPlayer() or not IsFirstTimePredicted()) then return end
    local set = Input.down[ply]
    if not set then
        set = {}
        Input.down[ply] = set
    end
    for id in pairs(Input.actions) do
        local changed = false
        if pressed and set[id] == nil and Input.KeyFor(ply, id) == button then
            set[id] = button
            changed = true
        elseif not pressed and set[id] == button then
            set[id] = nil
            changed = true
        end
        if changed then
            Input.events:Emit(pressed and "press" or "release", ply, id)
            Util.RunHook(pressed and "PLib.Input.Pressed" or "PLib.Input.Released", ply, id)
        end
    end
end

Input.Handle = handle

hook.Add("PlayerButtonDown", "PLib.Input", function(ply, button) handle(ply, button, true) end)
hook.Add("PlayerButtonUp", "PLib.Input", function(ply, button) handle(ply, button, false) end)

if CLIENT then
    function Input.SetKey(id, button)
        local action = Input.actions[id]
        return action ~= nil and Prefs.Set(action.convar, button)
    end

    function Input.Conflict(id)
        local key = Input.KeyFor(LocalPlayer(), id)
        if not key or key == 0 then return nil end
        return input.LookupKeyBinding(key)
    end

    function Input.KeyName(id)
        local key = Input.KeyFor(LocalPlayer(), id)
        return key and input.GetKeyName(key) or "?"
    end

    Input.hold = nil

    Net.Receive("p_lib.hold", function(data)
        if data.state == Input.HOLD_START then
            Input.hold = { started = CurTime(), duration = data.duration, ns = data.ns, label = data.label }
        else
            Input.hold = nil
        end
        Util.RunHook("PLib.Input.OnHold", data.state, data.duration, data.ns, data.label)
    end)

    function Input.HoldProgress()
        local hold = Input.hold
        if not hold then return nil end
        return math.min(1, (CurTime() - hold.started) / hold.duration), hold
    end

    hook.Add("HUDPaint", "PLib.Input.Hold", function()
        local fraction, hold = Input.HoldProgress()
        if not fraction then return end
        if Util.RunHook("PLib.Input.DrawHold", fraction, hold) == true then return end
        local w, h = math.floor(ScrW() * 0.18), math.max(6, math.floor(ScrH() * 0.008))
        local x, y = math.floor((ScrW() - w) / 2), math.floor(ScrH() * 0.6)
        surface.SetDrawColor(0, 0, 0, 160)
        surface.DrawRect(x - 2, y - 2, w + 4, h + 4)
        surface.SetDrawColor(124, 158, 255, 255)
        surface.DrawRect(x, y, math.floor(w * fraction), h)
        if hold.label ~= "" then
            draw.SimpleText(PLib.I18n.T(hold.ns, hold.label), "DermaDefaultBold", ScrW() / 2, y - 4, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
        end
    end)
else
    local function send(ply, state, hold)
        Net.Send("p_lib.hold", { state = state, duration = hold.duration, ns = hold.ns or "p_lib", label = hold.label or "" }, ply)
    end

    local function finish(ply, hold, state, reason)
        Input.holds[ply] = nil
        send(ply, state, hold)
        local fn = state == Input.HOLD_DONE and hold.onComplete or hold.onCancel
        if fn then Util.Protect("hold callback", fn, ply, reason) end
        if next(Input.holds) == nil then timer.Remove(HOLD_TIMER) end
    end

    local function check()
        local now = CurTime()
        for ply, hold in pairs(Input.holds) do
            if not IsValid(ply) or not ply:Alive() then
                finish(ply, hold, Input.HOLD_CANCEL, "dead")
            elseif hold.action and not Input.IsDown(ply, hold.action) then
                finish(ply, hold, Input.HOLD_CANCEL, "released")
            elseif hold.cancelOnMove and ply:GetPos():DistToSqr(hold.origin) > hold.moveTolerance ^ 2 then
                finish(ply, hold, Input.HOLD_CANCEL, "moved")
            elseif hold.target and (not IsValid(hold.target) or ply:GetPos():DistToSqr(hold.target:GetPos()) > hold.maxDistance ^ 2) then
                finish(ply, hold, Input.HOLD_CANCEL, "distance")
            elseif now >= hold.started + hold.duration then
                finish(ply, hold, Input.HOLD_DONE)
            end
        end
    end

    function Input.StartHold(ply, spec)
        assert(type(spec.duration) == "number" and spec.duration > 0, "Input.StartHold: duration required")
        if Input.holds[ply] then return false end
        local hold = {
            action = spec.action,
            duration = spec.duration,
            target = spec.target,
            maxDistance = spec.maxDistance or 128,
            cancelOnMove = spec.cancelOnMove ~= false,
            cancelOnDamage = spec.cancelOnDamage ~= false,
            moveTolerance = spec.moveTolerance or 48,
            onComplete = spec.onComplete,
            onCancel = spec.onCancel,
            ns = spec.ns,
            label = spec.label,
            started = CurTime(),
            origin = ply:GetPos(),
        }
        Input.holds[ply] = hold
        send(ply, Input.HOLD_START, hold)
        if not timer.Exists(HOLD_TIMER) then timer.Create(HOLD_TIMER, 0.05, 0, check) end
        return true
    end

    function Input.CancelHold(ply, reason)
        local hold = Input.holds[ply]
        if hold then finish(ply, hold, Input.HOLD_CANCEL, reason or "cancelled") end
    end

    Input.CheckHolds = check

    hook.Add("EntityTakeDamage", "PLib.Input", function(target)
        local hold = Input.holds[target]
        if hold and hold.cancelOnDamage then finish(target, hold, Input.HOLD_CANCEL, "damage") end
    end)

    hook.Add("PlayerDisconnected", "PLib.Input", function(ply)
        Input.holds[ply] = nil
        Input.down[ply] = nil
    end)
end
