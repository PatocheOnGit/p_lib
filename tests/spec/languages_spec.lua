local helpers = require("helpers")

describe("languages", function()
    it("ships Russian, Brazilian Portuguese and German", function()
        local w, PLib = helpers.world()
        local names = {}
        for _, entry in ipairs(PLib.I18n.Languages()) do names[entry.code] = entry.name end
        expect(names.ru):toBe("Русский")
        expect(names["pt-br"]):toBe("Português (Brasil)")
        expect(names.de):toBe("Deutsch")
        expect(PLib.Schema.Check(PLib.Config.defs["p_lib.language"], "pt-br")):toBe(true)

        local T = PLib.I18n.T
        expect(T("p_lib", "time.long.days", { n = 1 }, "ru")):toBe("1 день")
        expect(T("p_lib", "time.long.days", { n = 3 }, "ru")):toBe("3 дня")
        expect(T("p_lib", "time.long.days", { n = 11 }, "ru")):toBe("11 дней")
        expect(T("p_lib", "time.long.days", { n = 1 }, "pt-br")):toBe("1 dia")
        expect(T("p_lib", "time.long.days", { n = 2 }, "de")):toBe("2 Tage")
        expect(T("p_lib_lab", "screen.players", { n = 5 }, "ru")):toBe("5 игроков")
        expect(PLib.Format.Number(1234.5, 1, "pt-br")):toBe("1.234,5")
        helpers.noFailures(w)
    end)
end)
