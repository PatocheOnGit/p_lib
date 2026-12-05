local A = PLib.Get("p_lib_lab")
local Items, Entities, Trace = PLib.Items, PLib.Entities, PLib.Trace

A.screenPresses = A.screenPresses or 0

A.Config.Define("httpDemoUrl", { category = "demo", type = "string", maxLength = 200, pattern = "^https://[%w%-%.]+/?[%w%-%._~:/%?#@!%$&%*%+,;=%%]*$", default = "https://example.com/" })

Items.EnablePlayerInventories()

A.Data.Get("screen_presses", 0):Then(function(n) A.screenPresses = math.max(A.screenPresses, n) end)

local function economyFor(ply)
    return PLib.Capability("economy", ply, "Add")
end

A.Economy = economyFor

A.OnPlayerReady(function(ply)
    local data = A.Data.Player(ply)
    data.Increment("visits")
    data.Get("money"):Then(function(money)
        if not IsValid(ply) then return end
        if money == nil then
            money = A.Config.Get("startMoney")
            data.Set("money", money)
            Items.ForPlayer(ply):Then(function(inv)
                inv:Add(A.Items.Id("apple"), 3)
                inv:Add(A.Items.Id("key"), 1)
            end)
        end
        A.wallet[ply] = money
    end)
end)

A.Net.Answer("shop_buy", function(ply, data)
    local price = A.Config.Get("shopPrices")[data.item]
    local id = A.Items.Id(data.item)
    local def = Items.defs[id]
    if not price or not def or data.count < 1 or data.count > 20 then return false, "p_lib_lab.shop.unknown" end
    local inv = Items.Of(ply)
    if not inv then return false, "p_lib.items.not_ready" end
    local economy = economyFor(ply)
    local cost = price * data.count
    if not economy or economy.Get(ply) < cost then return false, "p_lib_lab.shop.no_money" end
    local itemData = def.data and { quality = math.random(1, 5) } or nil
    if inv:Room(id, itemData) < data.count then return false, "p_lib_lab.shop.no_room" end
    if cost > 0 and not economy.Add(ply, -cost) then return false, "p_lib_lab.shop.no_money" end
    inv:Add(id, data.count, itemData)
    return true, { balance = economy.Get(ply) }
end)

A.Net.Answer("shop_balance", function(ply)
    local economy = economyFor(ply)
    return true, { balance = economy and economy.Get(ply) or 0, provider = economy and economy.id or "" }
end)

A.Net.Answer("screen_press", function()
    A.screenPresses = A.screenPresses + 1
    A.Data.Set("screen_presses", A.screenPresses)
    return true, { count = A.screenPresses }
end)

local function spawnInFront(ctx, class, tag)
    local actor = ctx.actor
    if not IsValid(actor) then return end
    local tr = Trace.Eye(actor, 256)
    local ent, err = Entities.Spawn(class, {
        pos = tr.HitPos + tr.HitNormal * 4,
        ang = Angle(0, actor:EyeAngles().y + 180, 0),
        owner = actor,
        tag = tag,
        limit = 2,
        lifetime = 600,
        freeze = true,
    })
    ctx:Reply(ent and "packs.spawned" or "world.spawn_failed", { reason = err or "" })
end

A.Commands.Add("demo_crate", { privilege = "use", help = "commands.demo_packs", run = function(ctx) spawnInFront(ctx, "p_lib_lab_crate", "p_lib_lab.lootcrate") end })
A.Commands.Add("demo_screen", { privilege = "use", help = "commands.demo_packs", run = function(ctx) spawnInFront(ctx, "p_lib_lab_screen", "p_lib_lab.screen") end })

A.Commands.Add("demo_give", {
    privilege = "run",
    help = "commands.demo_packs",
    args = { { "item", "enum", values = { "apple", "medkit", "scrap", "gem", "key" } }, { "count", "int", min = 1, max = 100, optional = true, default = 1 } },
    run = function(ctx, args)
        local inv = IsValid(ctx.actor) and Items.Of(ctx.actor)
        if not inv then return end
        local added = inv:Add(A.Items.Id(args.item), args.count, args.item == "gem" and { quality = 5 } or nil)
        ctx:Reply("packs.given", { n = added, item = Items.Name(A.Items.Id(args.item), { n = added }) })
    end,
})

A.Commands.Add("demo_data", {
    privilege = "use",
    help = "commands.demo_packs",
    run = function(ctx)
        local actor = ctx.actor
        local target = IsValid(actor) and actor or nil
        PLib.Async.All({
            target and A.Data.Player(target).Get("visits", 0) or PLib.Async.Resolve(0),
            A.Data.Get("screen_presses", 0),
        }):Then(function(values)
            local path = A.Data.File("snapshot")
            local ok = PLib.Files.WriteJSON(path, { at = os.time(), visits = values[1], presses = values[2], map = game.GetMap() })
            local back, source = PLib.Files.ReadJSON(path)
            ctx:Reply("packs.data", { visits = values[1], presses = values[2], file = "data/" .. path, ok = tostring(ok and back ~= nil), source = source })
        end)
    end,
})

A.Commands.Add("demo_http", {
    privilege = "run",
    help = "commands.demo_packs",
    run = function(ctx)
        local url = A.Config.Get("httpDemoUrl")
        A.Http.Get(url):Then(function(res)
            ctx:Reply("packs.http_ok", { code = res.code, ms = math.floor(res.ms), bytes = #res.body, host = res.host })
        end, function(err)
            ctx:Reply("packs.http_refused", { reason = tostring(err) }, PLib.NOTIFY_ERROR)
        end)
    end,
})

A.Commands.Add("demo_integrations", {
    privilege = "use",
    help = "commands.demo_packs",
    run = function(ctx)
        local actor = IsValid(ctx.actor) and ctx.actor or nil
        local function id(name, subject)
            local provider = PLib.Capability(name, subject)
            return provider and provider.id or "-"
        end
        local economy = actor and economyFor(actor)
        local gamemode = PLib.Capability("gamemode")
        ctx:Reply("packs.integrations", {
            economy = economy and (economy.id .. " (" .. economy.Format(economy.Get(actor)) .. ")") or "-",
            job = id("job", actor),
            gamemode = gamemode and gamemode.Name() or "-",
            admin = id("admin"),
            owner = id("owner"),
        })
        for _, entry in ipairs(PLib.Integrations.Status()) do
            if entry.active then ctx:Print("  " .. entry.id .. ": " .. table.concat(entry.provides, ", ")) end
        end
    end,
})
