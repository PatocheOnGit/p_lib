local A = PLib.Get("p_lib_lab")

PLib.State.Define("p_lib_lab.score", { type = "int", min = 0, max = 1000000, default = 0, visibility = "all" })
PLib.State.Define("p_lib_lab.secret", { type = "string", maxLength = 32, default = "", visibility = "self" })
PLib.State.Define("p_lib_lab.staffnote", { type = "string", maxLength = 64, default = "", visibility = "privilege", privilege = "p_lib_lab.run" })
PLib.State.Define("p_lib_lab.hidden", { type = "bool", default = false, visibility = "none" })
PLib.State.Define("p_lib_lab.mood", { type = "string", maxLength = 24, default = "", visibility = "nearby", radius = 300 })

PLib.Input.Action("p_lib_lab.interact", { default = KEY_G or 17, help = "p_lib Lab: hold-to-interact key" })

A.Net.RegisterRequest("world", {
    privilege = "use",
    rate = { 6, 2 },
    fields = { { "action", "str", { max = 16, pattern = "^[%a]+$" } } },
    reply = { { "value", "str", 64 } },
})

A.Zone = {
    radius = 160,
}
