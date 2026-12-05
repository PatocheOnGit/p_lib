local A = PLib.Get("p_lib_lab")
local Web = PLib.Web

local LabWeb = {}
A.LabWeb = LabWeb

Web.RegisterApp("p_lib_lab.lab", { namespaces = { "p_lib_lab" } })

local MODELS = {
    "models/props_c17/oildrum001.mdl",
    "models/props_junk/watermelon01.mdl",
    "models/props_lab/huladoll.mdl",
    "models/props_c17/doll01.mdl",
    "models/props_junk/TrafficCone001a.mdl",
    "models/props_borealis/bluebarrel001.mdl",
    "models/props_c17/FurnitureChair001a.mdl",
    "models/props_interiors/pot01a.mdl",
}

local WORDS = { "alpha", "bravo", "charlie", "delta", "echo", "foxtrot", "golf", "hotel", "india", "juliett", "kilo", "lima" }

function LabWeb.Rows(count, seed)
    local rng = PLib.Random.New(seed or 7)
    local rows = {}
    for i = 1, count do
        rows[i] = {
            id = i,
            name = WORDS[rng:Int(1, #WORDS)] .. "-" .. rng:Int(100, 999),
            score = rng:Int(0, 100000),
            ratio = math.floor(rng:Float(100) * 10) / 10,
            online = rng:Bool(0.4),
        }
    end
    return rows
end

local function players()
    local list = {}
    for _, ply in ipairs(player.GetAll()) do
        local c = team.GetColor(ply:Team())
        list[#list + 1] = {
            sid = ply:IsBot() and "" or ply:SteamID64(),
            name = ply:Nick(),
            ping = ply:Ping(),
            team = team.GetName(ply:Team()),
            color = string.format("#%02x%02x%02x", c.r, c.g, c.b),
            bot = ply:IsBot(),
        }
    end
    return list
end

LabWeb.fps = LabWeb.fps or {}

local function live(view)
    local fps = LabWeb.fps
    fps[#fps + 1] = math.floor(1 / math.max(FrameTime(), 0.001))
    if #fps > 60 then table.remove(fps, 1) end
    view:Patch({
        ["server.fpsHistory"] = fps,
        ["server.time"] = os.date("%H:%M:%S"),
        ["server.fps"] = math.floor(1 / math.max(FrameTime(), 0.001)),
        ["server.map"] = game.GetMap(),
        ["server.lua"] = math.floor(collectgarbage("count")),
        players = players(),
    })
end

local HANDLERS = {
    ping = { fn = function() return { at = SysTime() } end },
    ["profile.save"] = {
        schema = {
            type = "struct",
            fields = {
                name = { type = "string", maxLength = 24 },
                age = { type = "int", min = 0, max = 255 },
                color = { type = "string", maxLength = 16 },
                news = { type = "bool" },
            },
        },
        fn = function(_, data) return A.Net.RequestAsync("web_profile", data) end,
    },
    ["rows.reload"] = {
        schema = { type = "struct", fields = { count = { type = "int", min = 0, max = 20000 }, seed = { type = "int", min = 0, max = 2147483647 } } },
        fn = function(view, data)
            local started = SysTime()
            view:Set("rows", LabWeb.Rows(data.count, data.seed))
            return { luaMs = math.floor((SysTime() - started) * 10000) / 10 }
        end,
    },
    ["theme.set"] = {
        schema = { type = "string", maxLength = 32, pattern = "^[%w_]+$" },
        fn = function(_, id)
            if not PLib.UI or not PLib.UI.Theme.themes[id] then return false end
            PLib.Prefs.Set("p_lib_ui_theme", id)
            return true
        end,
    },
    notify = {
        schema = { type = "string", maxLength = 120 },
        fn = function(_, text)
            A.Notify("web.notified", { text = text }, "info")
        end,
    },
    close = { fn = function(view) if IsValid(view.frame) then view.frame:Close() end end },
    command = {
        schema = { type = "enum", values = { "gallery", "gallery_charts", "demo_integrations", "demo_data" } },
        fn = function(view, command)
            if IsValid(view.frame) then view.frame:Close() end
            RunConsoleCommand("p_lib_lab", command)
        end,
    },
    ["items.use"] = { schema = { type = "int", min = 1, max = 256 }, fn = function(_, slot) return PLib.Items.Action("use", slot) end },
    ["items.destroy"] = { schema = { type = "int", min = 1, max = 256 }, fn = function(_, slot) return PLib.Items.Action("destroy", slot) end },
    ["items.move"] = {
        schema = { type = "struct", fields = { from = { type = "int", min = 1, max = 256 }, to = { type = "int", min = 1, max = 256 }, count = { type = "int", min = 0, max = 100000, default = 0 } } },
        fn = function(_, d) return PLib.Items.Action("move", d.from, d.to, d.count) end,
    },
    ["shop.buy"] = {
        schema = { type = "struct", fields = { item = { type = "string", maxLength = 32, pattern = "^[%w_]+$" }, count = { type = "int", min = 1, max = 20 } } },
        fn = function(_, d)
            return A.Net.RequestAsync("shop_buy", d):Then(function(r) return { balance = r.balance, text = PLib.Format.Money(r.balance) } end)
        end,
    },
    ["shop.balance"] = {
        fn = function()
            return A.Net.RequestAsync("shop_balance"):Then(function(r) return { balance = r.balance, text = PLib.Format.Money(r.balance), provider = r.provider } end)
        end,
    },
}

function LabWeb.Inventory()
    local inv = PLib.Items.Mine()
    if not inv then return { ready = false, items = {}, slots = 0, weight = 0, maxWeight = 0 } end
    return { ready = true, items = PLib.Items.Describe(inv), slots = inv.slots, weight = math.floor(inv:Weight() * 10) / 10, maxWeight = inv.maxWeight }
end

function LabWeb.Catalog()
    local out = {}
    local prices = A.Config.Get("shopPrices")
    for _, short in ipairs(PLib.Util.SortedKeys(prices)) do
        local id = A.Items.Id(short)
        local def = PLib.Items.defs[id]
        if def then out[#out + 1] = { id = short, name = PLib.Items.Name(id, { n = 1 }), icon = def.icon, price = prices[short], priceText = PLib.Format.Money(prices[short]), stack = def.stack, weight = def.weight } end
    end
    return out
end

hook.Add("PLib.Items.Synced", "p_lib_lab.web", function()
    local view = LabWeb.view
    if view and Web.active[view] then view:Set("inventory", LabWeb.Inventory()) end
end)

function LabWeb.Open()
    local themes = PLib.UI and PLib.UI.Theme.List() or {}
    local view = Web.Window("p_lib_lab.lab", {
        title = A.L("web.title"),
        icon = "palette",
        size = { w = 0.6, h = 0.7, minW = 640, minH = 420, maxW = 1600, maxH = 1100 },
        handlers = HANDLERS,
        state = PLib.Serialize.Object({
            models = MODELS,
            themes = themes,
            colors = A.WebColors,
            rows = LabWeb.Rows(2000),
            inventory = LabWeb.Inventory(),
            shop = LabWeb.Catalog(),
            ["web.supported"] = true,
        }),
        onReady = function(v)
            live(v)
            timer.Create("p_lib_lab.web." .. v.id, 1, 0, function()
                if not Web.active[v] then return timer.Remove("p_lib_lab.web." .. v.id) end
                live(v)
            end)
        end,
        onClose = function(v) timer.Remove("p_lib_lab.web." .. v.id) end,
    })
    LabWeb.view = view
    return view
end

A.Commands.Add("web", { realm = "client", privilege = "use", help = "commands.web", run = function() LabWeb.Open() end })
