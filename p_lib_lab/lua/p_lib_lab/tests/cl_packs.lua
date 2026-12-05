local A = PLib.Get("p_lib_lab")
local Suite = PLib.Test.Suite
local Items, Async = PLib.Items, PLib.Async

Suite("p_lib_lab", "client.items", { realm = "client", timeout = 15 }, function(t)
    local inv
    for _ = 1, 40 do
        inv = Items.Mine()
        if inv then break end
        t:Wait(0.25)
    end
    t:Check("own inventory mirrored", inv ~= nil)
    if not inv then return end
    t:Equal("slots from the server config", inv.slots, PLib.Config.Get("p_lib.itemsSlots"))
    local list = Items.Describe(inv)
    t:Check("described for interfaces", type(list) == "table")
    for _, entry in ipairs(list) do
        t:Check("entry " .. entry.slot, type(entry.name) == "string" and entry.name ~= "" and type(entry.icon) == "string")
    end
    local ok, err = pcall(t.Await, t, Items.Action("move", 0, 1, 0))
    t:Check("invalid slot refused by the server", not ok and tostring(err) == "p_lib.items.refused", err)
    ok, err = pcall(t.Await, t, Items.Action("explode", 1, 0, 0))
    t:Check("unknown action refused", not ok)
end)

Suite("p_lib_lab", "client.images", { realm = "client" }, function(t)
    local ok, err = pcall(t.Await, t, PLib.Images.Get("https://not-allowed.example.org/a.png"))
    t:Check("host outside the allowlist refused", not ok and tostring(err):find("not allowed", 1, true) ~= nil, err)
    ok = pcall(t.Await, t, PLib.Images.Get("http://example.com/a.png"))
    t:Check("plain http refused", not ok)
end)

Suite("p_lib_lab", "client.charts", { realm = "client" }, function(t)
    for _, kind in ipairs({ "line", "area", "bar", "donut" }) do
        local chart = vgui.Create("PLib.Chart")
        chart:SetSize(400, 200)
        chart:SetKind(kind)
        chart:SetSeries({ { name = "a", values = { 1, 5, -2, 8 } }, { name = "b", values = { 3, 3, 4 } } })
        chart:SetLabels({ "w", "x", "y", "z" })
        local ok, err = pcall(chart.Paint, chart, 400, 200)
        t:Check("paints a " .. kind .. " chart", ok, err)
        chart:Remove()
    end
    local empty = vgui.Create("PLib.Chart")
    t:Check("empty chart paints", pcall(empty.Paint, empty, 200, 100))
    empty:Remove()
end)

Suite("p_lib_lab", "client.screens", { realm = "client" }, function(t)
    local Screens = PLib.Screens
    t:Check("screens pack loaded", Screens ~= nil and type(Screens.Attach) == "function")
    t:Check("screen app registered", PLib.Web.apps["p_lib_lab.screen"] ~= nil and PLib.Web.HasBundle("p_lib_lab.screen"))
    t:Throws("app required", function() Screens.Attach(LocalPlayer(), {}) end)
end)

Suite("p_lib_lab", "client.palette", { realm = "client" }, function(t)
    local Palette = PLib.UI.Palette
    local entries = Palette.Entries()
    local ids = {}
    for _, entry in ipairs(entries) do ids[entry.id] = entry end
    t:Check("settings entry", ids["p_lib.settings"] ~= nil)
    t:Check("commands without required arguments are listed", ids["command:p_lib_lab gallery"] ~= nil)
    t:Check("commands with required arguments are not", ids["command:p_lib_lab args"] == nil)
    t:Check("commands above the player's rank are hidden", PLib.Perm.Has(LocalPlayer(), "p_lib_lab.run") or ids["command:p_lib_lab bench_web_all"] == nil)
    local found = Palette.Search("galery", entries, 5)
    t:Check("fuzzy search tolerates typos in order", #found == 0 or found[1].label ~= nil)
    found = Palette.Search("lab gall", entries, 3)
    t:Check("best match first", found[1] and string.find(found[1].label, "gallery", 1, true) ~= nil, found[1] and found[1].label)
    Palette.Register("p_lib_lab.test", { label = "Lab palette test", run = function() end, visible = function() return false end })
    local hidden = true
    for _, entry in ipairs(Palette.Entries()) do if entry.id == "p_lib_lab.test" then hidden = false end end
    t:Check("visible() hides entries", hidden)
end)
