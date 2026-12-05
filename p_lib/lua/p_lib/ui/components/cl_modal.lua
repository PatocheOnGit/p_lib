local UI = PLib.UI
local S, Draw, Theme = UI.S, UI.Draw, UI.Theme

function UI.Modal(title, build, spec)
    local backdrop = vgui.Create("EditablePanel")
    backdrop:SetSize(ScrW(), ScrH())
    backdrop:MakePopup()
    backdrop.Paint = function(_, w, h)
        Draw.Box(0, 0, w, h, Theme.Color("overlay"))
    end
    local frame = vgui.Create("PLib.Frame", backdrop)
    frame:SetTitle(title)
    frame:SetSizeSpec(spec or { w = 0.28, h = 0.22, minW = 360, minH = 180, maxW = 640, maxH = 480 })
    frame:SetAlpha(255)
    frame.OnClose = function()
        if IsValid(backdrop) then backdrop:Remove() end
    end
    backdrop.OnMousePressed = function() frame:Close() end
    UI.On("ScaleChanged", backdrop, function(panel) panel:SetSize(ScrW(), ScrH()) end)
    build(frame:GetBody(), frame)
    return frame
end

function UI.Confirm(title, message, confirmLabel, onConfirm, danger)
    return UI.Modal(title, function(body, frame)
        local footer = vgui.Create("Panel", body)
        footer:Dock(BOTTOM)
        UI.ScaledTall(footer, 34)
        local confirm = vgui.Create("PLib.Button", footer)
        confirm:SetLabel(confirmLabel or PLib.L("ui.confirm"))
        confirm:SetVariant(danger and "danger" or "primary")
        confirm:Dock(RIGHT)
        confirm:SizeToContentsX(18)
        confirm.DoClick = function()
            frame:Close()
            if onConfirm then onConfirm() end
        end
        local cancel = vgui.Create("PLib.Button", footer)
        cancel:SetLabel(PLib.L("ui.cancel"))
        cancel:Dock(RIGHT)
        cancel:DockMargin(0, 0, S(8), 0)
        cancel:SizeToContentsX(18)
        cancel.DoClick = function() frame:Close() end
        local text = UI.Label(body, message, "md")
        text:SetWrap(true)
        text:Dock(TOP)
    end)
end

function UI.Prompt(title, message, default, onSubmit, opts)
    opts = opts or {}
    return UI.Modal(title, function(body, frame)
        local footer = vgui.Create("Panel", body)
        footer:Dock(BOTTOM)
        UI.ScaledTall(footer, 34)
        local entry
        local function submit()
            local value = entry:GetValue()
            if opts.validator and opts.validator(value) ~= true then return end
            frame:Close()
            if onSubmit then onSubmit(value) end
        end
        local ok = vgui.Create("PLib.Button", footer)
        ok:SetLabel(opts.confirmLabel or PLib.L("ui.ok"))
        ok:SetVariant("primary")
        ok:Dock(RIGHT)
        ok:SizeToContentsX(18)
        ok.DoClick = submit
        local cancel = vgui.Create("PLib.Button", footer)
        cancel:SetLabel(PLib.L("ui.cancel"))
        cancel:Dock(RIGHT)
        cancel:DockMargin(0, 0, S(8), 0)
        cancel:SizeToContentsX(18)
        cancel.DoClick = function() frame:Close() end
        if message and message ~= "" then
            local text = UI.Label(body, message, "md")
            text:SetWrap(true)
            text:Dock(TOP)
        end
        entry = vgui.Create("PLib.TextEntry", body)
        entry:Dock(TOP)
        entry:DockMargin(0, S(8), 0, 0)
        entry:SetValue(default or "")
        if opts.maxLength then entry:SetMaxLength(opts.maxLength) end
        if opts.validator then entry:SetValidator(opts.validator) end
        entry.OnEnter = submit
        entry:RequestFocus()
    end)
end
