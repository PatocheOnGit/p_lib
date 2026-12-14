local S = PLib.Self

S.Config.Define("screensDistance", { category = "screens", type = "int", default = 700, min = 64, max = 4096, replicated = true })
S.Config.Define("screensFps", { category = "screens", type = "int", default = 30, min = 1, max = 60, replicated = true })
S.Config.Define("screensMax", { category = "screens", type = "int", default = 6, min = 1, max = 32, replicated = true })
S.Config.Define("screensUnload", { category = "screens", type = "int", default = 10, min = 0, max = 600, replicated = true })

PLib.Prefs.Define("p_lib_screens_disable", { type = "bool", default = false, category = "performance", help = "p_lib: hide web screens on entities (saves performance)" })
