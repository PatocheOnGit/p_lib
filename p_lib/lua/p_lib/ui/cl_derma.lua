local UI = PLib.UI

local Derma = { originals = {} }
UI.Derma = Derma

local function active()
    return PLib.Config.Get("p_lib.restyleDerma") == true and PLib.Prefs.Get("p_lib_ui_derma") ~= false
end

Derma.Active = active

local function wrap(name, replacement)
    local original = _G[name]
    if type(original) ~= "function" or Derma.originals[name] then return end
    Derma.originals[name] = original
    _G[name] = function(...)
        if active() then
            local ok, result = pcall(replacement, ...)
            if ok then return result end
            PLib.Log.Warn("restyled %s failed, using the original: %s", name, tostring(result))
        end
        return original(...)
    end
end

wrap("Derma_Message", function(text, title, buttonText)
    return UI.Modal(title or "", function(body, frame)
        local footer = vgui.Create("Panel", body)
        footer:Dock(BOTTOM)
        UI.ScaledTall(footer, 34)
        local ok = vgui.Create("PLib.Button", footer)
        ok:SetLabel(buttonText or PLib.L("ui.ok"))
        ok:SetVariant("primary")
        ok:Dock(RIGHT)
        ok:SizeToContentsX(18)
        ok.DoClick = function() frame:Close() end
        local label = UI.Label(body, text or "", "md")
        label:SetWrap(true)
        label:Dock(TOP)
    end)
end)

wrap("Derma_Query", function(text, title, ...)
    local buttons = { ... }
    return UI.Modal(title or "", function(body, frame)
        local footer = vgui.Create("Panel", body)
        footer:Dock(BOTTOM)
        UI.ScaledTall(footer, 34)
        for i = #buttons - 1, 1, -2 do
            local label, fn = buttons[i], buttons[i + 1]
            if label then
                local button = vgui.Create("PLib.Button", footer)
                button:SetLabel(label)
                button:SetVariant(i == 1 and "primary" or "subtle")
                button:Dock(RIGHT)
                button:DockMargin(UI.S(8), 0, 0, 0)
                button:SizeToContentsX(18)
                button.DoClick = function()
                    frame:Close()
                    if fn then fn() end
                end
            end
        end
        local label = UI.Label(body, text or "", "md")
        label:SetWrap(true)
        label:Dock(TOP)
    end)
end)

wrap("Derma_StringRequest", function(title, text, default, onEnter, onCancel, okText)
    local submitted = false
    local frame
    frame = UI.Prompt(title or "", text, default, function(value)
        submitted = true
        if onEnter then onEnter(value) end
    end, { confirmLabel = okText })
    local close = frame.OnClose
    frame.OnClose = function(self)
        if close then close(self) end
        if not submitted and onCancel then onCancel(default or "") end
    end
    return frame
end)
