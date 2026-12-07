local UI = PLib.UI or {}
PLib.UI = UI

local S, Net = PLib.Self, PLib.Net

PLib.Loader.Send("p_lib/thirdparty/cl_rndx.lua")

S.Config.Define("uiTheme", { category = "interface", type = "string", maxLength = 32, pattern = "^[%w_]+$", default = "dark", replicated = true })
S.Config.Define("uiThemeChoice", { category = "interface", type = "bool", default = true, replicated = true })
S.Config.Define("uiAccent", { category = "interface", type = "color", default = Color(124, 158, 255), replicated = true })
S.Config.Define("uiShaders", { category = "interface", type = "bool", default = true, replicated = true })
S.Config.Define("toasts", { category = "interface", type = "bool", default = true, replicated = true })
S.Config.Define("toastPosition", { category = "interface", type = "enum", values = { "right", "left", "top", "bottom" }, default = "right", replicated = true })
S.Config.Define("toastSeconds", { category = "interface", type = "int", default = 5, min = 2, max = 20, replicated = true })
S.Config.Define("restyleDerma", { category = "interface", type = "bool", default = false, replicated = true })
S.Config.Define("fontFallbackLanguages", { category = "interface", type = "list", of = { type = "string", maxLength = 8, pattern = "^%a+$" }, maxItems = 32, default = { "ru", "uk", "bg", "el", "ja", "ko", "zh" }, replicated = true })

PLib.Prefs.Define("p_lib_ui_theme", {
    type = "string", maxLength = 32, pattern = "^[%w_]*$", default = "", category = "interface", widget = "theme", order = 1,
    visible = function() return PLib.Config.Get("p_lib.uiThemeChoice") end,
    help = "p_lib: interface theme (empty = server default)",
})
PLib.Prefs.Define("p_lib_ui_scale", { type = "number", default = 1, min = 0.8, max = 1.25, step = 0.05, category = "interface", widget = "percent", order = 2, help = "p_lib: interface scale (0.8 - 1.25)" })
PLib.Prefs.Define("p_lib_ui_blur", { type = "bool", default = true, category = "interface", order = 3, help = "p_lib: blur behind windows" })
PLib.Prefs.Define("p_lib_ui_motion", { type = "bool", default = true, category = "interface", order = 4, help = "p_lib: interface animations" })
PLib.Prefs.Define("p_lib_ui_derma", {
    type = "bool", default = true, category = "interface", order = 5,
    visible = function() return PLib.Config.Get("p_lib.restyleDerma") end,
    help = "p_lib: restyle GMod popups when the server allows it",
})
PLib.Prefs.Define("p_lib_palette_key", { type = "int", default = 0, min = 0, max = 512, category = "controls", widget = "key", help = "p_lib: key that opens the command palette (button code, 0 = none; or bind a key to p_lib palette)" })

Net.Register("p_lib.ui.open", { dir = "toClient", fields = { { "page", "str", { max = 32, pattern = "^[%w_]*$" } } } })

S.Commands.Add("palette", {
    realm = "client",
    help = "commands.help.palette",
    run = function() if UI.Palette then UI.Palette.Open() end end,
})

S.Commands.Add("menu", {
    help = "commands.help.menu",
    chat = { "plib" },
    args = { { "page", "string", max = 32, optional = true, default = "" } },
    run = function(ctx, args)
        if SERVER and IsValid(ctx.actor) and ctx.actor ~= PLib.Console then
            local page = string.match(args.page, "^[%w_]*$") and args.page or ""
            Net.Send("p_lib.ui.open", { page = page }, ctx.actor)
        end
    end,
})
