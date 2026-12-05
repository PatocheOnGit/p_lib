local A = PLib.Get("p_lib_lab")
A.dropinLoaded = true

PLib.Capabilities.Provide("economy", "p_lib_lab.demo", {
    priority = -100,
    detect = function() return A.Config.Get("demoEconomy") end,
    Format = function(amount) return PLib.Format.Number(amount, 0) .. " Lab$" end,
})
