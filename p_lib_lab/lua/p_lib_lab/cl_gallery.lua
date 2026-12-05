local A = PLib.Get("p_lib_lab")
local UI = PLib.UI
local S, Draw, Theme, Fonts = UI.S, UI.Draw, UI.Theme, UI.Fonts

local Gallery = {}
A.Gallery = Gallery

local function row(parent, height)
    local panel = vgui.Create("Panel", parent)
    panel:Dock(TOP)
    panel:DockMargin(0, 0, 0, S(8))
    UI.ScaledTall(panel, height or 34)
    return panel
end

local function controls(tab)
    local scroll = vgui.Create("PLib.ScrollPanel", tab)
    scroll:Dock(FILL)
    local buttons = row(scroll)
    for _, variant in ipairs({ "primary", "success", "warning", "danger", "subtle", "ghost" }) do
        local b = vgui.Create("PLib.Button", buttons)
        b:SetVariant(variant)
        b:SetLabel(variant)
        b:Dock(LEFT)
        b:DockMargin(0, 0, S(6), 0)
        b:SizeToContentsX(14)
        b.DoClick = function() A.Notify(variant, nil, PLib.NOTIFY_INFO) end
    end
    local icon = vgui.Create("PLib.IconButton", buttons)
    icon:SetIcon("settings")
    icon:Dock(LEFT)
    UI.SetTooltip(icon, A.L("gallery.tooltip"))
    local loading = vgui.Create("PLib.Button", buttons)
    loading:SetLabel("…")
    loading:SetLoading(true)
    loading:Dock(LEFT)
    loading:SetWide(S(80))

    local toggles = row(scroll, 30)
    local toggle = vgui.Create("PLib.Toggle", toggles)
    toggle:SetLabel(A.L("gallery.toggle"))
    toggle:Dock(LEFT)
    toggle:SetWide(S(220))
    local check = vgui.Create("PLib.Checkbox", toggles)
    check:SetLabel(A.L("gallery.checkbox"))
    check:Dock(LEFT)
    check:SetWide(S(220))

    local slider = vgui.Create("PLib.Slider", row(scroll, 30))
    slider:Dock(FILL)
    slider:SetRange(0, 100, 1)
    slider:SetValue(40, true)

    local entry = vgui.Create("PLib.TextEntry", row(scroll))
    entry:Dock(FILL)
    entry:SetPlaceholder(A.L("gallery.placeholder"))
    entry:SetMaxLength(24)
    entry:SetCounter(true)
    entry:SetValidator(function(text) return not string.find(text, "%d") end)

    local dropdown = vgui.Create("PLib.Dropdown", row(scroll))
    dropdown:Dock(LEFT)
    dropdown:SetWide(S(260))
    dropdown:SetPlaceholder(A.L("gallery.choose"))
    dropdown:SetOptions({ { value = "a", label = "Alpha", icon = "star" }, { value = "b", label = "Beta" }, { value = "c", label = "Gamma" } })

    local popups = row(scroll)
    local specs = {
        { A.L("gallery.confirm"), function() UI.Confirm(A.L("gallery.confirm"), A.L("gallery.confirm_text"), nil, function() A.Notify("gallery.confirmed", nil, PLib.NOTIFY_SUCCESS) end, true) end },
        { A.L("gallery.prompt"), function() UI.Prompt(A.L("gallery.prompt"), A.L("gallery.prompt_text"), "", function(v) A.Notify("gallery.prompted", { value = v }) end, { maxLength = 32 }) end },
        { A.L("gallery.menu"), function()
            UI.Menu({
                { label = "Copy", icon = "copy", onClick = function() end },
                { label = "Submenu", icon = "more", submenu = { { label = "One" }, { label = "Two", checked = true } } },
                { separator = true },
                { label = "Delete", icon = "trash", danger = true, onClick = function() end },
                { label = "Disabled", disabled = true },
            })
        end },
    }
    for _, spec in ipairs(specs) do
        local b = vgui.Create("PLib.Button", popups)
        b:SetLabel(spec[1])
        b:Dock(LEFT)
        b:DockMargin(0, 0, S(6), 0)
        b:SizeToContentsX(14)
        b.DoClick = spec[2]
    end
end

local function lists(tab)
    local tbl = vgui.Create("PLib.Table", tab)
    tbl:Dock(FILL)
    tbl:SetColumns({
        { key = "id", label = "#", ratio = 0.5, sortable = true },
        { key = "name", label = A.L("gallery.name"), ratio = 2, sortable = true },
        { key = "score", label = "Score", ratio = 1, sortable = true, format = function(r) return PLib.Format.Number(r.score) end },
    })
    local rows = {}
    local rng = PLib.Random.New(5)
    for i = 1, 2000 do rows[i] = { id = i, name = "Player " .. i, score = rng:Int(0, 100000) } end
    tbl:SetRows(rows)
    tbl.OnSort = function(self, key, direction)
        table.sort(rows, function(a, b)
            if direction == "asc" then return a[key] < b[key] end
            return a[key] > b[key]
        end)
        self:SetRows(rows)
    end
    tbl.OnRowRightClick = function(_, r) UI.Menu({ { label = r.name, icon = "user" } }) end
end

local function feedback(tab)
    local scroll = vgui.Create("PLib.ScrollPanel", tab)
    scroll:Dock(FILL)
    local toasts = row(scroll)
    for kind, label in pairs({ [PLib.NOTIFY_INFO] = "info", [PLib.NOTIFY_SUCCESS] = "success", [PLib.NOTIFY_WARNING] = "warning", [PLib.NOTIFY_ERROR] = "error" }) do
        local b = vgui.Create("PLib.Button", toasts)
        b:SetLabel(label)
        b:Dock(LEFT)
        b:DockMargin(0, 0, S(6), 0)
        b:SizeToContentsX(14)
        b.DoClick = function() A.Notify("gallery.toast", { kind = label }, kind) end
    end
    local progress = vgui.Create("PLib.Progress", row(scroll, 16))
    progress:Dock(FILL)
    progress:SetFraction(0.66)
    progress:SetLabel("66 %")
    local badges = row(scroll, 24)
    for _, kind in ipairs({ "info", "success", "warning", "danger", "neutral" }) do
        local badge = vgui.Create("PLib.Badge", badges)
        badge:SetKind(kind)
        badge:SetText(kind)
        badge:Dock(LEFT)
        badge:DockMargin(0, 0, S(6), 0)
    end
    local spinner = vgui.Create("PLib.Spinner", row(scroll, 40))
    spinner:Dock(LEFT)
    spinner:SetWide(S(40))
    local avatar = vgui.Create("PLib.Avatar", row(scroll, 48))
    avatar:Dock(LEFT)
    avatar:SetWide(S(48))
    avatar:SetPlayer(LocalPlayer())
end

local function icons(tab)
    local scroll = vgui.Create("PLib.ScrollPanel", tab)
    scroll:Dock(FILL)
    local grid = vgui.Create("PLib.Grid", scroll)
    grid:Dock(TOP)
    grid:SetMinCellWidth(150)
    grid:SetCellHeight(36)
    for _, name in ipairs(UI.Icons.List()) do
        local cell = vgui.Create("Panel", grid)
        cell.Paint = function(_, w, h)
            Draw.Box(0, 0, w, h, Theme.Color("surface"), S(4))
            Draw.Icon(name, S(8), math.floor((h - S(20)) / 2), S(20), Theme.Color("text"))
            Draw.Text(name, Fonts.Get("sm"), S(36), h / 2, Theme.Color("textMuted"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end
end

local function shapes(tab)
    local canvas = vgui.Create("Panel", tab)
    canvas:Dock(FILL)
    canvas.Paint = function(_, w, h)
        local radius = S(14)
        local size = math.min(S(160), math.floor(w / 5))
        Draw.Text(Draw.UsesShaders() and "RNDX" or A.L("gallery.no_shaders"), Fonts.Get("md", "semibold"), S(10), S(4), Theme.Color("text"))
        Draw.Shadow(S(10), S(40), size, size, radius, S(16), S(24))
        Draw.Box(S(10), S(40), size, size, Theme.Color("primary"), radius)
        Draw.Outline(S(20) + size, S(40), size, size, Theme.Color("success"), S(3), radius)
        Draw.Circle(S(30) + size * 2.5, S(40) + size / 2, size / 2, Theme.Color("warning"))
        UI.Shapes.Fill(S(40) + size * 3, S(40), size, size, Theme.Color("danger"), "cut", radius)
        UI.Shapes.Arc(S(50) + size * 4.5, S(40) + size / 2, size * 0.4, -90, -90 + 360 * ((RealTime() * 0.3) % 1), S(8), Theme.Color("info"))
        Draw.Text(A.L("gallery.shapes_hint"), Fonts.Get("sm"), S(10), S(60) + size, Theme.Color("textMuted"))
    end
    local bench = vgui.Create("PLib.Button", tab)
    bench:Dock(BOTTOM)
    bench:SetLabel(A.L("gallery.bench"))
    bench.DoClick = function() Gallery.BenchShapes() end
end

local function charts(tab)
    local scroll = vgui.Create("PLib.ScrollPanel", tab)
    scroll:Dock(FILL)
    local grid = vgui.Create("PLib.Grid", scroll)
    grid:Dock(TOP)
    grid:SetMinCellWidth(360)
    grid:SetCellHeight(240)
    grid:SetGap(10)
    local days = {}
    for i = 1, 7 do days[i] = A.L("gallery.day", { n = i }) end
    local function chart(kind, series, labels, title)
        local card = vgui.Create("PLib.Card", grid)
        card:SetTitle(title)
        local c = vgui.Create("PLib.Chart", card)
        c:Dock(FILL)
        c:SetKind(kind)
        c:SetSeries(series)
        c:SetLabels(labels)
        return c
    end
    chart("line", { { name = A.L("gallery.series_a"), values = { 12, 19, 14, 22, 30, 27, 35 } }, { name = A.L("gallery.series_b"), values = { 8, 11, 17, 15, 18, 24, 21 } } }, days, A.L("gallery.chart_line"))
    chart("bar", { { name = A.L("gallery.series_a"), values = { 5, -3, 8, 12, 6, 9, 4 } }, { name = A.L("gallery.series_b"), values = { 3, 4, 6, 7, 9, -2, 5 } } }, days, A.L("gallery.chart_bar"))
    local fps = chart("area", { { name = "FPS", values = {} } }, {}, A.L("gallery.chart_live"))
    chart("donut", { { name = "", values = { 45, 25, 20, 10 } } }, { "Lua", "Net", "UI", "Web" }, A.L("gallery.chart_donut"))
    local history = {}
    timer.Create("p_lib_lab.gallery.fps", 0.5, 0, function()
        if not IsValid(fps) then return timer.Remove("p_lib_lab.gallery.fps") end
        history[#history + 1] = math.floor(1 / math.max(FrameTime(), 0.001))
        if #history > 30 then table.remove(history, 1) end
        fps:SetSeries({ { name = "FPS", values = history } })
    end)
end

local function themes(tab)
    local dropdown = vgui.Create("PLib.Dropdown", row(tab))
    dropdown:Dock(LEFT)
    dropdown:SetWide(S(260))
    local options = {}
    for _, id in ipairs(Theme.List()) do options[#options + 1] = { value = id, label = id } end
    dropdown:SetOptions(options)
    dropdown:SetValue(Theme.Get().id, true)
    dropdown.OnSelect = function(_, id) PLib.Prefs.Set("p_lib_ui_theme", id) end
    local swatches = vgui.Create("Panel", tab)
    swatches:Dock(FILL)
    swatches.Paint = function(_, w)
        local size = S(54)
        local x, y = 0, S(10)
        for _, name in ipairs(Theme.COLORS) do
            if x + size > w then x, y = 0, y + size + S(24) end
            Draw.Box(x, y, size, size, Theme.Color(name), S(6))
            Draw.Outline(x, y, size, size, Theme.Color("border"), 1, S(6))
            Draw.Text(name, Fonts.Get("xs"), x, y + size + S(2), Theme.Color("textMuted"))
            x = x + size + S(10)
        end
    end
end

function Gallery.Open()
    local frame = UI.Frame(A.L("gallery.title"), { w = 0.6, h = 0.7, minW = 640, minH = 420, maxW = 1400, maxH = 1000 })
    frame:SetIcon("palette")
    frame:SetRememberKey("p_lib_lab.gallery")
    local tabs = vgui.Create("PLib.Tabs", frame:GetBody())
    tabs:Dock(FILL)
    tabs:AddTab("controls", A.L("gallery.controls"), "wrench", controls)
    tabs:AddTab("lists", A.L("gallery.lists"), "document", lists)
    tabs:AddTab("feedback", A.L("gallery.feedback"), "bell", feedback)
    tabs:AddTab("icons", A.L("gallery.icons"), "star", icons)
    tabs:AddTab("shapes", A.L("gallery.shapes"), "stats", shapes)
    tabs:AddTab("charts", A.L("gallery.charts"), "stats", charts)
    tabs:AddTab("themes", A.L("gallery.themes"), "palette", themes)
    Gallery.frame = frame
    Gallery.tabs = tabs
    return frame:Open()
end

function Gallery.BenchShapes()
    local color = Theme.Color("primary")
    local results = {}
    local shaders = Draw.UsesShaders()
    results.shaders = shaders
    hook.Add("HUDPaint", "p_lib_lab.shapes_bench", function()
        hook.Remove("HUDPaint", "p_lib_lab.shapes_bench")
        local started = SysTime()
        for i = 1, 3000 do Draw.Box(i % 400, 100 + (i % 50), 40, 40, color, 10) end
        results.drawMs = PLib.Math.Round((SysTime() - started) * 1000, 3)
        started = SysTime()
        for i = 1, 3000 do draw.RoundedBox(10, i % 400, 100 + (i % 50), 40, 40, color) end
        results.roundedBoxMs = PLib.Math.Round((SysTime() - started) * 1000, 3)
        PLib.Bench.Report("ui.shapes", results)
    end)
end

A.Commands.Add("gallery", { realm = "client", privilege = "use", help = "commands.gallery", run = function() Gallery.Open() end })
A.Commands.Add("bench_shapes", { realm = "client", privilege = "run", help = "commands.bench", run = function() Gallery.BenchShapes() end })
