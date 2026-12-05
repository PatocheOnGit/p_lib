local helpers = require("helpers")

local function await(w, promise, seconds)
    local done, value, err
    promise:Then(function(v) done, value = true, v end, function(e) done, err = true, e end)
    w:Advance(seconds or 1)
    if not done then error("promise still pending", 2) end
    return value, err
end

local function bootPlayer(w, opts)
    local ply = w:AddPlayer(opts or { group = "user", name = "Player" })
    w:Advance(1)
    return ply, w:Client(ply).env.PLib
end

describe("packs", function()
    it("sends allowed HTTP requests only, within the size and rate limits", function()
        local w, PLib = helpers.world()
        local Config = PLib.Config
        w.http = { requests = {}, responder = function(req)
            if req.url:find("/big", 1, true) then return 200, string.rep("x", 2048) end
            return 200, '{"ok":true}'
        end }
        Config.Set("p_lib.httpEnabled", true)
        Config.Set("p_lib.httpHosts", { "api.example.com" })
        Config.Set("p_lib.httpMaxBytes", 1024)
        Config.Set("p_lib.httpPerMinute", 2)
        w:Advance(0.2)
        local res = await(w, PLib.Http.Get("https://api.example.com/v1"))
        expect(res and res.code):toBe(200)
        expect(PLib.Http.JSON(res).ok):toBe(true)
        local _, err = await(w, PLib.Http.Get("https://api.example.com/big"))
        expect(err):toBe("response too large")
        _, err = await(w, PLib.Http.Get("https://evil.example.com/"))
        expect(tostring(err):find("not allowed", 1, true) ~= nil):toBe(true)
        local sent = #w.http.requests
        _, err = await(w, PLib.Http.Get("https://api.example.com/again"))
        expect(tostring(err):find("rate limited", 1, true) ~= nil):toBe(true)
        expect(#w.http.requests):toBe(sent)
        for _, req in ipairs(w.http.requests) do expect(req.url:find("^https://api%.example%.com/") ~= nil):toBe(true) end
        helpers.noLuaErrors(w)
    end)

    it("never calls out while HTTP is disabled", function()
        local w, PLib = helpers.world()
        w.http = { requests = {}, responder = function() return 200, "" end }
        local _, err = await(w, PLib.Http.Get("https://api.example.com/"))
        expect(tostring(err):find("disabled", 1, true) ~= nil):toBe(true)
        expect(#w.http.requests):toBe(0)
    end)

    it("gives each player an inventory synced to its owner only", function()
        local w, PLib = helpers.world()
        local alice, aliceLib = bootPlayer(w, { group = "user", name = "Alice" })
        local bob, bobLib = bootPlayer(w, { group = "user", name = "Bob" })
        w:Advance(1)
        local mine = aliceLib.Items.Mine()
        expect(mine ~= nil):toBe(true)
        expect(mine:Count("p_lib_lab.apple")):toBe(3)
        expect(mine:Count("p_lib_lab.key")):toBe(1)
        local seen = 0
        for key in pairs(bobLib.Items.mirrors) do
            if key == PLib.Items.PlayerKey(alice) then seen = seen + 1 end
        end
        expect(seen):toBe(0)
        alice:SetHealth(50)
        local appleSlot
        for _, entry in ipairs(mine:List()) do if entry.id == "p_lib_lab.apple" then appleSlot = entry.slot end end
        local _, err = await(w, aliceLib.Items.Action("use", appleSlot))
        expect(err):toBe(nil)
        expect(alice:Health()):toBe(60)
        expect(aliceLib.Items.Mine():Count("p_lib_lab.apple")):toBe(2)
        local keySlot
        for _, entry in ipairs(aliceLib.Items.Mine():List()) do if entry.id == "p_lib_lab.key" then keySlot = entry.slot end end
        _, err = await(w, aliceLib.Items.Action("destroy", keySlot))
        expect(err):toBe("p_lib.items.refused")
        _, err = await(w, aliceLib.Items.Action("move", 999, 1))
        expect(err):toBe("p_lib.items.refused")
        alice:SetHealth(100)
        _, err = await(w, aliceLib.Items.Action("use", appleSlot))
        expect(aliceLib.Items.Mine():Count("p_lib_lab.apple")):toBe(2)
        expect(PLib.Items.Of(bob):Count("p_lib_lab.apple")):toBe(3)
        helpers.noLuaErrors(w)
    end)

    it("sells through the lab wallet and refuses without money or room", function()
        local w, PLib = helpers.world()
        local A = PLib.Get("p_lib_lab")
        local ply, lib = bootPlayer(w)
        w:Advance(1)
        local labClient = lib.Get("p_lib_lab")
        local balance = await(w, labClient.Net.RequestAsync("shop_balance"))
        expect(balance.provider):toBe("p_lib_lab.wallet")
        expect(balance.balance):toBe(A.Config.Get("startMoney"))
        local bought = await(w, labClient.Net.RequestAsync("shop_buy", { item = "medkit", count = 1 }))
        expect(bought.balance):toBe(A.Config.Get("startMoney") - A.Config.Get("shopPrices").medkit)
        expect(PLib.Items.Of(ply):Count("p_lib_lab.medkit")):toBe(1)
        local p = labClient.Net.RequestAsync("shop_buy", { item = "gem", count = 20 })
        w:Advance(0.2)
        local _, err = await(w, p)
        expect(err):toBe("p_lib_lab.shop.no_money")
        _, err = await(w, labClient.Net.RequestAsync("shop_buy", { item = "key", count = 1 }))
        expect(err):toBe("p_lib_lab.shop.unknown")
        A.wallet[ply] = 100000
        PLib.Items.Of(ply):Add("p_lib_lab.scrap", 230)
        _, err = await(w, labClient.Net.RequestAsync("shop_buy", { item = "medkit", count = 20 }))
        expect(err):toBe("p_lib_lab.shop.no_room")
        expect(A.wallet[ply]):toBe(100000)
        helpers.noLuaErrors(w)
    end)

    it("exports and imports settings from the console", function()
        local w, PLib = helpers.world()
        PLib.Config.Set("p_lib_lab.count", 9)
        w:ServerCommand("p_lib config_export p_lib_lab")
        expect(w.server.data["p_lib/exports/p_lib_lab.json"] ~= nil):toBe(true)
        PLib.Config.Reset("p_lib_lab.count")
        w:ServerCommand("p_lib config_import p_lib_lab")
        expect(PLib.Config.Get("p_lib_lab.count")):toBe(9)
    end)
end)
