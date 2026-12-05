local Web = PLib.Web

local function fallbackNotice(parent, view)
    local label = vgui.Create("DLabel", parent)
    label:Dock(FILL)
    label:SetContentAlignment(5)
    label:SetWrap(true)
    label:SetText(PLib.L("web.unavailable", { reason = PLib.L("web.reason." .. tostring(view.reason)) }))
    return label
end

function Web.Window(appId, opts)
    opts = opts or {}
    local UI = PLib.UI
    local frame
    if UI and UI.Frame then
        frame = UI.Frame(opts.title or appId, opts.size)
        if opts.icon then frame:SetIcon(opts.icon) end
        if opts.rememberKey then frame:SetRememberKey(opts.rememberKey) end
    else
        frame = vgui.Create("DFrame")
        frame:SetTitle(opts.title or appId)
        frame:SetSize(math.floor(ScrW() * 0.5), math.floor(ScrH() * 0.6))
        frame:Center()
    end
    local body = frame.GetBody and frame:GetBody() or frame
    local viewOpts = {}
    for k, v in pairs(opts) do viewOpts[k] = v end
    viewOpts.parent = body
    viewOpts.fallback = opts.fallback or fallbackNotice
    local view = Web.Open(appId, viewOpts)
    view.frame = frame
    local onRemove = frame.OnRemove
    function frame:OnRemove()
        view:Close()
        if onRemove then onRemove(self) end
    end
    if frame.Open then frame:Open() else frame:MakePopup() end
    return view, frame
end
