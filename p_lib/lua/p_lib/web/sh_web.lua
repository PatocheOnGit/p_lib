local Web = PLib.Web or { bundles = {}, apps = {} }
PLib.Web = Web

local S = PLib.Self

S.Config.Define("webEnabled", { category = "web", type = "bool", default = true, replicated = true })
S.Config.Define("webPool", { category = "web", type = "int", default = 1, min = 0, max = 4, replicated = true })
S.Config.Define("webImageHosts", { category = "web", type = "list", of = { type = "string", maxLength = 96, pattern = "^[%w%-%.%*]+$" }, maxItems = 16, default = {}, replicated = true })

PLib.Prefs.Define("p_lib_web_disable", { type = "bool", default = false, category = "performance", help = "p_lib: never use web interfaces (native fallback)" })
PLib.Prefs.Define("p_lib_web_dev", { type = "string", maxLength = 128, default = "", category = "advanced", advanced = true, help = "p_lib: dev server URL for web apps (needs developer 1, localhost only)" })

function Web.ValidHost(host)
    return type(host) == "string" and #host <= 96 and string.find(host, "^[%w%-%.%*]+$") ~= nil and string.find(host, "%.") ~= nil
end
