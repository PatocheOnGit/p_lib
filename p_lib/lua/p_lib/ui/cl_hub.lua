local UI = PLib.UI
local S, Draw, Theme, Fonts = UI.S, UI.Draw, UI.Theme, UI.Fonts
local Config, Prefs, Schema, I18n, Text = PLib.Config, PLib.Prefs, PLib.Schema, PLib.I18n, PLib.Text

local Hub = {}
UI.Hub = Hub

local function phrase(ns, key)
    local text = I18n.T(ns, key)
    if text == ns .. "." .. key then return nil end
    return text
end

local function label(ns, name)
    return phrase(ns, "config." .. name) or name
end

function Hub.CategoryLabel(ns, category)
    return phrase(ns, "config.category." .. category) or phrase("p_lib", "hub.category." .. category)
        or (string.upper(string.sub(category, 1, 1)) .. string.sub(category, 2))
end

local function capitalize(text)
    return string.upper(string.sub(text, 1, 1)) .. string.sub(text, 2)
end

local function keyName(code)
    if not code or code <= 0 then return PLib.L("hub.key_none") end
    local name = input.GetKeyName(code)
    return name and string.upper(name) or tostring(code)
end

local function choices(def, valueLabel)
    local options = {}
    if def.widget == "language" then
        options[1] = { value = "", label = PLib.L("hub.server_default") }
        for _, lang in ipairs(I18n.Languages()) do options[#options + 1] = { value = lang.code, label = lang.name } end
    elseif def.widget == "theme" then
        options[1] = { value = "", label = PLib.L("hub.server_default") }
        for _, id in ipairs(UI.Theme.List()) do
            options[#options + 1] = { value = id, label = phrase("p_lib", "hub.theme." .. id) or capitalize(id) }
        end
    else
        for _, v in ipairs(def.values) do options[#options + 1] = { value = v, label = valueLabel and valueLabel(v) or tostring(v) } end
    end
    return options
end

local function keyEditor(parent, value, commit)
    local button = vgui.Create("PLib.Button", parent)
    local current = value
    local function show() button:SetLabel(button.capturing and PLib.L("hub.key_press") or keyName(current)) end
    button.DoClick = function()
        if button.capturing then return end
        button.capturing = true
        input.StartKeyTrapping()
        show()
    end
    button.DoRightClick = function()
        button.capturing = false
        current = 0
        commit(0)
        show()
    end
    local think = button.Think
    button.Think = function(self)
        if think then think(self) end
        if not self.capturing or not input.IsKeyTrapping() then return end
        local code = input.CheckKeyTrapping()
        if not code then return end
        self.capturing = false
        if code ~= KEY_ESCAPE then
            current = code
            commit(code)
        end
        show()
    end
    UI.SetTooltip(button, PLib.L("hub.key_hint"))
    show()
    return button, function(v)
        current = v
        if not button.capturing then show() end
    end
end

local function encode(value)
    local json = util.TableToJSON({ value }) or "[null]"
    return string.sub(json, 2, -2)
end

local function parseJSON(def, text)
    local data = util.JSONToTable("[" .. (text or "") .. "]")
    if type(data) ~= "table" then return nil end
    local ok, clean = Schema.Check(def, data[1])
    if not ok then return nil end
    return clean
end

local function numberBounds(def)
    return def.min ~= nil and def.max ~= nil and (def.max - def.min) <= 100000
end

function Hub.Editor(parent, def, value, commit, valueLabel)
    local kind = def.type
    if def.widget == "key" then return keyEditor(parent, value, commit) end
    if def.widget == "percent" then
        local slider = vgui.Create("PLib.Slider", parent)
        slider:SetRange(def.min or 0, def.max or 1, def.step or 0.05)
        slider:SetFormat(function(v) return math.floor(v * 100 + 0.5) .. " %" end)
        slider:SetValue(value, true)
        slider.OnRelease = function(_, v) commit(v) end
        slider.OnMouseWheeled = nil
        return slider, function(v) if not slider.dragging then slider:SetValue(v, true) end end
    end
    if def.widget == "language" or def.widget == "theme" or kind == "enum" then
        local dropdown = vgui.Create("PLib.Dropdown", parent)
        dropdown:SetOptions(choices(def, valueLabel))
        dropdown:SetValue(value, true)
        dropdown.OnSelect = function(_, v) commit(v) end
        return dropdown, function(v) dropdown:SetValue(v, true) end
    end
    if kind == "bool" then
        local toggle = vgui.Create("PLib.Toggle", parent)
        toggle:SetValue(value == true, true)
        toggle.OnChange = function(_, v) commit(v) end
        return toggle, function(v) toggle:SetValue(v == true, true) end
    elseif (kind == "int" or kind == "number") and numberBounds(def) then
        local slider = vgui.Create("PLib.Slider", parent)
        slider:SetRange(def.min, def.max, kind == "int" and 1 or math.max(0.01, (def.max - def.min) / 100))
        slider:SetValue(value, true)
        slider.OnRelease = function(_, v) commit(v) end
        slider.OnMouseWheeled = nil
        return slider, function(v) if not slider.dragging then slider:SetValue(v, true) end end
    end
    local entry = vgui.Create("PLib.TextEntry", parent)
    local toText, fromText
    if kind == "string" and def.withheld then
        toText = function() return "" end
        fromText = function(text)
            if text == "" then return nil end
            local ok, clean = Schema.Check(def, text)
            return ok and clean or nil
        end
        if def.maxLength then entry:SetMaxLength(def.maxLength) end
        entry:SetPlaceholder(PLib.L("hub.secret"))
    elseif kind == "string" then
        toText = function(v) return v or "" end
        fromText = function(text) local ok, clean = Schema.Check(def, text) return ok and clean or nil end
        if def.maxLength then entry:SetMaxLength(def.maxLength) end
    elseif kind == "int" or kind == "number" then
        toText = function(v) return tostring(v) end
        fromText = function(text) local ok, clean = Schema.Check(def, tonumber(text)) return ok and clean or nil end
    elseif kind == "color" then
        toText = function(v) return v and PLib.Color.ToHex(v, (v.a or 255) < 255) or "" end
        fromText = function(text) return PLib.Color.Hex(text) end
    else
        toText = encode
        fromText = function(text) return parseJSON(def, text) end
    end
    local saved = toText(value)
    entry:SetValue(saved)
    entry:SetValidator(function(text) return (def.withheld and text == "") or fromText(text) ~= nil end)
    local function save(self)
        local text = self:GetValue()
        if text == saved then return end
        local parsed = fromText(text)
        if parsed == nil then return end
        saved = text
        commit(parsed)
        if def.withheld and IsValid(self) then
            saved = ""
            self:SetValue("")
        end
    end
    entry.OnEnter = save
    local loseFocus = entry.OnLoseFocus
    entry.OnLoseFocus = function(self, ...)
        if loseFocus then loseFocus(self, ...) end
        save(self)
    end
    if kind == "color" then
        local paint = entry.Paint
        entry.Paint = function(self, w, h)
            paint(self, w, h)
            local swatch = fromText(self:GetValue())
            if swatch then Draw.Box(w - h + S(6), S(6), h - S(12), h - S(12), swatch, S(3)) end
        end
    end
    return entry, function(v)
        if entry:HasFocus() then return end
        saved = toText(v)
        entry:SetValue(saved)
    end
end

local ROW = {}

function ROW:Init()
    UI.ScaledTall(self, 62)
    self:DockMargin(0, 0, 0, S(6))
end

function ROW:Setup(spec)
    self.spec = spec
    self.editor, self.update = Hub.Editor(self, spec.def, spec.get(), function(value)
        spec.set(value)
        if IsValid(self) then self:InvalidateLayout() end
    end, spec.valueLabel)
    self.reset = vgui.Create("PLib.IconButton", self)
    self.reset:SetIcon("refresh")
    self.reset.DoClick = function()
        spec.reset()
        self:Refresh()
        self:InvalidateLayout()
    end
    UI.SetTooltip(self.reset, PLib.L("ui.reset"))
end

function ROW:Refresh()
    if self.update then self.update(self.spec.get()) end
end

function ROW:PerformLayout(w, h)
    if not self.spec then return end
    local editorW = math.min(S(320), math.floor(w * 0.45))
    local button = S(28)
    self.reset:SetSize(button, button)
    self.reset:SetPos(w - button - S(10), math.floor((h - button) / 2))
    self.reset:SetVisible(not self.spec.isDefault())
    local editorH = self.spec.def.type == "bool" and S(28) or S(32)
    self.editor:SetSize(editorW, editorH)
    self.editor:SetPos(w - editorW - button - S(20), math.floor((h - editorH) / 2))
    self.textRoom = w - editorW - button - S(40)
    self.lines = {}
    if self.spec.description then
        local font = Fonts.Get("sm")
        self.lines = Draw.Wrap(self.spec.description, font, math.max(S(80), self.textRoom - S(14)))
        self.lineHeight = select(2, Draw.TextSize("Ag", font))
    end
    local want = math.max(S(62), S(58) + #self.lines * (self.lineHeight or 0))
    if h ~= want then self:SetTall(want) end
end

function ROW:Paint(w, h)
    if not self.spec then return end
    Draw.Box(0, 0, w, h, Theme.Color("surface"), S(Theme.Get().radius))
    local room = self.textRoom or w
    Draw.Text(Draw.Ellipsis(self.spec.label, Fonts.Get("md", "semibold"), room - S(14)), Fonts.Get("md", "semibold"), S(14), S(12), Theme.Color("text"))
    for i, line in ipairs(self.lines or {}) do
        Draw.Text(line, Fonts.Get("sm"), S(14), S(34) + (i - 1) * self.lineHeight, Theme.Color("textMuted"))
    end
    local modified = not self.spec.isDefault()
    local detail
    if self.spec.hideKey then
        detail = modified and PLib.L("hub.modified") or ""
    else
        detail = self.spec.key .. (modified and ("  \226\128\162  " .. PLib.L("hub.modified")) or "")
    end
    Draw.Text(Draw.Ellipsis(detail, Fonts.Get("xs"), room - S(14)), Fonts.Get("xs"), S(14), h - S(12), Theme.Color(modified and "warning" or "textMuted"), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
end

vgui.Register("PLib.HubRow", ROW, "Panel")

local function serverSpecs(ns)
    local specs = {}
    for _, key in ipairs(Config.Keys(ns)) do
        local def = Config.defs[key]
        specs[#specs + 1] = {
            key = key,
            label = label(ns, def.name),
            description = phrase(ns, "config." .. def.name .. ".desc"),
            valueLabel = function(v) return phrase(ns, "config." .. def.name .. "." .. tostring(v)) or tostring(v) end,
            category = def.category,
            categoryLabel = Hub.CategoryLabel(ns, def.category),
            def = def,
            get = function() return Config.Get(key) end,
            set = function(value) Config.Set(key, value) end,
            reset = function() Config.Reset(key) end,
            isDefault = function() return Config.IsDefault(key) end,
        }
    end
    return specs
end

local PREF_GROUPS = { general = 1, interface = 2, sound = 3, controls = 4, performance = 5 }

function Hub.PrefOwner(convar)
    if string.sub(convar, 1, 6) == "p_lib_" then return "p_lib", string.sub(convar, 7) end
    local best
    for _, entry in ipairs(PLib.Addons.list) do
        local prefix = entry.manifest.prefix or entry.id
        if string.sub(convar, 1, #prefix + 1) == prefix .. "_" and (not best or #prefix > #best.prefix) then
            best = { id = entry.id, prefix = prefix }
        end
    end
    if best then return best.id, string.sub(convar, #best.prefix + 2) end
end

local function helpLabel(def, convar)
    local text = def.label or def.help
    if not text or text == "" then return convar end
    text = string.gsub(text, "^[%w_ ]+: ", "")
    text = string.gsub(text, "%s*%b()%s*$", "")
    return capitalize(text)
end

local function prefShown(def)
    if def.hidden then return false end
    if def.advanced then
        local developer = GetConVar("developer")
        if not developer or developer:GetInt() <= 0 then return false end
    end
    if def.visible and not def.visible() then return false end
    return true
end

local function prefSpecs()
    local specs = {}
    for _, convar in ipairs(PLib.Util.SortedKeys(Prefs.defs)) do
        local def = Prefs.defs[convar]
        if prefShown(def) then
            local ns, name = Hub.PrefOwner(convar)
            local group, groupLabel, rank
            if def.advanced then
                group, groupLabel, rank = "advanced", Hub.CategoryLabel("p_lib", "advanced"), 1000
            elseif ns == "p_lib" then
                group = def.category or "general"
                groupLabel, rank = Hub.CategoryLabel("p_lib", group), PREF_GROUPS[group] or 6
            else
                local ctx = ns and PLib.Get(ns)
                group, groupLabel, rank = "addon:" .. (ns or "other"), ctx and ctx.name or (ns or "?"), 100
            end
            local base = ns and ("prefs." .. name)
            specs[#specs + 1] = {
                key = convar,
                hideKey = true,
                label = (base and phrase(ns, base)) or helpLabel(def, convar),
                description = base and phrase(ns, base .. ".desc"),
                valueLabel = function(v)
                    if v == "" then return PLib.L("hub.server_default") end
                    return (base and phrase(ns, base .. "." .. tostring(v))) or tostring(v)
                end,
                category = group,
                categoryLabel = groupLabel,
                rank = rank,
                def = def,
                get = function() return Prefs.Get(convar) end,
                set = function(value) Prefs.Set(convar, value) end,
                reset = function() Prefs.Set(convar, def.default) end,
                isDefault = function() return PLib.Util.Equal(Prefs.Get(convar), def.default) end,
            }
        end
    end
    local position = {}
    for i, spec in ipairs(specs) do position[spec] = i end
    table.sort(specs, function(a, b)
        if a.rank ~= b.rank then return a.rank < b.rank end
        if a.categoryLabel ~= b.categoryLabel then return a.categoryLabel < b.categoryLabel end
        if (a.def.order or 50) ~= (b.def.order or 50) then return (a.def.order or 50) < (b.def.order or 50) end
        return position[a] < position[b]
    end)
    return specs
end

function Hub.Pages()
    local pages = { { header = true, label = PLib.L("hub.preferences") }, { id = "prefs", label = PLib.L("hub.my_preferences"), icon = "user" } }
    local server = {}
    for _, ns in ipairs(Config.Namespaces()) do
        if PLib.Perm.Has(LocalPlayer(), ns .. ".config") then
            local ctx = PLib.Get(ns)
            server[#server + 1] = { id = ns, label = ctx and ctx.name or ns, icon = "settings", badge = #Config.Keys(ns) }
        end
    end
    if #server > 0 then
        pages[#pages + 1] = { header = true, label = PLib.L("hub.server") }
        for _, page in ipairs(server) do pages[#pages + 1] = page end
    end
    return pages
end

function Hub.Specs(page)
    if page == "prefs" then return prefSpecs() end
    return serverSpecs(page)
end

function Hub.Open(page)
    if IsValid(Hub.frame) then Hub.frame:Close() end
    Config.RequestAll()
    local frame = UI.Frame(PLib.L("hub.title"), { w = 0.55, h = 0.68, minW = 640, minH = 420, maxW = 1300, maxH = 960 })
    frame:SetIcon("settings")
    frame:SetRememberKey("hub")
    Hub.frame = frame
    local body = frame:GetBody()
    local sidebar = vgui.Create("PLib.Sidebar", body)
    sidebar:Dock(LEFT)
    sidebar:DockMargin(0, 0, S(12), 0)
    local right = vgui.Create("Panel", body)
    right:Dock(FILL)
    local search = vgui.Create("PLib.TextEntry", right)
    search:Dock(TOP)
    search:SetPlaceholder(PLib.L("ui.search"))
    search:DockMargin(0, 0, 0, S(8))
    local scroll = vgui.Create("PLib.ScrollPanel", right)
    scroll:Dock(FILL)
    frame.rows = {}

    local function build(id)
        scroll:Clear()
        frame.rows = {}
        frame.page = id
        local query = search:GetValue()
        local groups, order = {}, {}
        for _, spec in ipairs(Hub.Specs(id)) do
            local inDescription = spec.description and string.find(string.lower(spec.description), string.lower(query), 1, true)
            if query == "" or Text.Fuzzy(query, spec.label .. " " .. spec.key) or inDescription then
                if not groups[spec.category] then
                    groups[spec.category] = {}
                    order[#order + 1] = spec.category
                end
                table.insert(groups[spec.category], spec)
            end
        end
        local shown = 0
        if id == "prefs" and query == "" then
            local intro = UI.Label(scroll, PLib.L("hub.prefs_intro"), "sm")
            intro:SetColorToken("textMuted")
            intro:SetWrap(true)
            intro:Dock(TOP)
            intro:DockMargin(S(2), 0, S(2), S(10))
        end
        for _, category in ipairs(order) do
            local list = groups[category]
            if #order > 1 and list[1].categoryLabel then
                local heading = UI.Label(scroll, list[1].categoryLabel, "lg", "semibold")
                heading:Dock(TOP)
                heading:DockMargin(S(2), shown == 0 and 0 or S(10), 0, S(6))
                UI.ScaledTall(heading, 28)
            end
            for _, spec in ipairs(list) do
                local row = vgui.Create("PLib.HubRow", scroll)
                row:Dock(TOP)
                row:Setup(spec)
                frame.rows[spec.key] = row
                shown = shown + 1
            end
        end
        if shown == 0 then
            local empty = UI.Label(scroll, PLib.L("hub.empty"), "md")
            empty:SetColorToken("textMuted")
            empty:Dock(TOP)
        end
    end

    local function refreshPages()
        local pages = Hub.Pages()
        sidebar:SetItems(pages)
        local wanted = frame.page or (page ~= "" and page) or "prefs"
        local exists = false
        for _, item in ipairs(pages) do if item.id == wanted then exists = true end end
        sidebar:SetActive(exists and wanted or "prefs", true)
        build(sidebar:GetActive())
    end

    frame.Rebuild = function()
        frame:SetTitle(PLib.L("hub.title"))
        search:SetPlaceholder(PLib.L("ui.search"))
        refreshPages()
    end
    sidebar.OnSelect = function(_, id) build(id) end
    search.OnValueChanged = function() build(frame.page) end
    hook.Add("PLib.Config.OnFullSnapshot", frame, function() refreshPages() end)
    hook.Add("PLib.Perm.OnChanged", frame, function() refreshPages() end)
    hook.Add("PLib.Config.OnChanged", frame, function(_, key)
        local row = frame.rows[key]
        if IsValid(row) then row:Refresh() row:InvalidateLayout() end
    end)
    refreshPages()
    return frame:Open()
end

Prefs.OnChanged("p_lib_language", "PLib.Hub.Language", function()
    if IsValid(Hub.frame) and Hub.frame.Rebuild then Hub.frame.Rebuild() end
end)

PLib.Net.Receive("p_lib.ui.open", function(data)
    Hub.Open(data.page)
end)
