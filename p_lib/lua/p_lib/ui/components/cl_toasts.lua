local UI = PLib.UI
local S, Draw, Theme, Fonts = UI.S, UI.Draw, UI.Theme, UI.Fonts

local Toasts = { list = {}, max = 5 }
UI.Toasts = Toasts

local KINDS = {
    [PLib.NOTIFY_INFO] = { token = "info", icon = "info", sound = "buttons/lightswitch2.wav" },
    [PLib.NOTIFY_SUCCESS] = { token = "success", icon = "success", sound = "buttons/button14.wav" },
    [PLib.NOTIFY_ERROR] = { token = "danger", icon = "error", sound = "buttons/button10.wav" },
    [PLib.NOTIFY_WARNING] = { token = "warning", icon = "warning", sound = "buttons/button16.wav" },
}

local HOOK = "PLib.UI.Toasts"

function Toasts.Enabled()
    return PLib.Config.Get("p_lib.toasts") == true
end

local function layout(width)
    local font = Fonts.Get("md", "medium")
    return font, width - S(58)
end

function Toasts.Push(text, kind, opts)
    opts = opts or {}
    local spec = KINDS[kind or PLib.NOTIFY_INFO] or KINDS[PLib.NOTIFY_INFO]
    local toast = {
        text = text,
        spec = spec,
        started = RealTime(),
        life = opts.seconds or PLib.Config.Get("p_lib.toastSeconds"),
        shown = 0,
    }
    table.insert(Toasts.list, 1, toast)
    while #Toasts.list > Toasts.max do table.remove(Toasts.list) end
    if opts.sound ~= false then
        if PLib.Audio and PLib.Audio.Play then
            PLib.Audio.Play(spec.sound, { category = "ui" })
        else
            surface.PlaySound(spec.sound)
        end
    end
    hook.Add("HUDPaint", HOOK, Toasts.Paint)
    return toast
end

function Toasts.Clear()
    Toasts.list = {}
    hook.Remove("HUDPaint", HOOK)
end

function Toasts.Paint()
    local now = RealTime()
    local width = math.min(S(380), math.floor(ScrW() * 0.32))
    local font, textWidth = layout(width)
    local position = PLib.Config.Get("p_lib.toastPosition")
    local margin = S(16)
    local y = position == "top" and margin or (position == "bottom" and ScrH() - margin or math.floor(ScrH() * 0.62))
    local remaining = {}
    for _, toast in ipairs(Toasts.list) do
        local age = now - toast.started
        if age < toast.life then
            remaining[#remaining + 1] = toast
            local target = age > toast.life - 0.3 and 0 or 1
            toast.shown = UI.Approach(toast.shown, target, 12)
            local lines = toast.lines
            if not lines or toast.wrapWidth ~= textWidth then
                lines = Draw.Wrap(toast.text, font, textWidth)
                toast.lines, toast.wrapWidth = lines, textWidth
            end
            local lineHeight = select(2, Draw.TextSize("Ag", font))
            local h = math.max(S(44), #lines * lineHeight + S(20))
            local x
            if position == "left" then
                x = margin - (1 - toast.shown) * (width + margin)
            elseif position == "right" then
                x = ScrW() - width - margin + (1 - toast.shown) * (width + margin)
            else
                x = math.floor((ScrW() - width) / 2)
            end
            local top = position == "bottom" and (y - h) or y
            surface.SetAlphaMultiplier(toast.shown)
            Draw.Shadow(x, top, width, h, S(6), S(10), S(12))
            Draw.Box(x, top, width, h, Theme.Color("header"), S(6))
            Draw.Box(x, top, S(4), h, Theme.Color(toast.spec.token), S(2))
            local icon = S(20)
            Draw.Icon(toast.spec.icon, x + S(14), top + math.floor((h - icon) / 2), icon, Theme.Color(toast.spec.token))
            for i, line in ipairs(lines) do
                Draw.Text(line, font, x + S(44), top + S(10) + (i - 1) * lineHeight, Theme.Color("text"))
            end
            surface.SetAlphaMultiplier(1)
            local step = (h + S(8)) * toast.shown
            if position == "bottom" then y = y - step else y = y + step end
        end
    end
    Toasts.list = remaining
    if #remaining == 0 then hook.Remove("HUDPaint", HOOK) end
end

hook.Add("PLib.Notify.Show", "PLib.UI.Toasts", function(kind, text, ns)
    if not Toasts.Enabled() then return end
    Toasts.Push(text, kind)
    MsgC(Color(124, 158, 255), "[" .. tostring(ns or "p_lib") .. "] ", color_white, text, "\n")
    return true
end)
