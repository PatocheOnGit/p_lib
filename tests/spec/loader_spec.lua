local helpers = require("helpers")

local function boot()
    local w, PLib = helpers.world({ roots = { "p_lib/lua/", "tests/fixtures/lua/" } })
    local states = {}
    for _, entry in ipairs(PLib.Addons.list) do states[entry.id] = entry end
    return w, PLib, states
end

local function hasProblem(PLib, id, needle)
    for _, issue in ipairs(PLib.Addons.problems) do
        if issue.id == id and string.find(issue.text, needle, 1, true) then return true end
    end
    return false
end

describe("addon loader", function()
    it("loads dependencies before the addons that need them", function()
        local _, PLib, states = boot()
        expect(states.fx_base.state):toBe("loaded")
        expect(states.fx_child.state):toBe("loaded")
        expect(PLib.Get("fx_child").sawBase):toBe(1)
        local order = table.concat(PLib.fxOrder, ",")
        expect(order:find("fx_base", 1, true) < order:find("fx_child", 1, true)):toBe(true)
        expect(order:find("fx_child", 1, true) < order:find("fx_soft", 1, true)):toBe(true)
    end)

    it("loads each addon's language files in its namespace", function()
        local _, PLib = boot()
        expect(PLib.I18n.T("fx_base", "hello", { name = "Ana" }, "fr")):toBe("Bonjour Ana")
        expect(PLib.I18n.T("fx_base", "hello", { name = "Ana" }, "en")):toBe("Hello Ana")
    end)

    it("isolates an addon that fails and skips the addons that need it", function()
        local _, PLib, states = boot()
        expect(states.fx_broken.state):toBe("failed")
        expect(PLib.fxRanAfterBroken == nil):toBe(true)
        expect(states.fx_dep_broken.state):toBe("skipped")
        expect(PLib.fxRanDepBroken == nil):toBe(true)
        expect(hasProblem(PLib, "fx_dep_broken", "failed to load")):toBe(true)
    end)

    it("refuses addons that need a newer p_lib or a newer dependency", function()
        local _, PLib, states = boot()
        expect(states.fx_newer.state):toBe("skipped")
        expect(PLib.fxRanNewer == nil):toBe(true)
        expect(hasProblem(PLib, "fx_newer", "requires p_lib ^9.0")):toBe(true)
        expect(states.fx_old_dep.state):toBe("skipped")
        expect(hasProblem(PLib, "fx_old_dep", "fx_base ^2.0 but 1.2.0")):toBe(true)
    end)

    it("reports invalid manifests and unknown modules without loading them", function()
        local _, PLib, states = boot()
        expect(hasProblem(PLib, "fx_bad.lua", "invalid id")):toBe(true)
        expect(hasProblem(PLib, "fx_unknown.lua", "unknown p_lib module teleportation")):toBe(true)
        expect(states.fx_unknown == nil):toBe(true)
    end)

    it("contains dependency cycles to the addons involved", function()
        local _, PLib, states = boot()
        expect(states.fx_cycle_a.state):toBe("skipped")
        expect(states.fx_cycle_b.state):toBe("skipped")
        expect(PLib.fxRanCycle == nil):toBe(true)
        expect(hasProblem(PLib, "fx_cycle_a", "dependency cycle")):toBe(true)
        expect(states.fx_base.state):toBe("loaded")
    end)

    it("loads the same addons on clients", function()
        local w = boot()
        local ply = w:AddPlayer({ group = "superadmin" })
        local client = w:Client(ply).env.PLib
        expect(client.Get("fx_child").sawBase):toBe(1)
        expect(client.Addons.byId.fx_broken.state):toBe("failed")
    end)

    it("tells superadmins about loading problems", function()
        local w = boot()
        local ply = w:AddPlayer({ group = "superadmin" })
        local notices = w:Client(ply).notices
        expect(#notices >= 1):toBe(true)
        expect(notices[#notices].text:find("problems", 1, true) ~= nil):toBe(true)
        local regular = w:AddPlayer({ group = "user" })
        expect(#w:Client(regular).notices):toBe(0)
    end)

    it("prints a status report", function()
        local w = boot()
        w:ServerCommand("p_lib status")
        expect(w:LogContains("fx_broken")):toBe(true)
        expect(w:LogContains("dependency cycle")):toBe(true)
    end)
end)
