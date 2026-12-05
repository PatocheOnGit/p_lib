return {
    id = "p_lib_lab",
    name = "p_lib Lab",
    version = "1.0.0",
    prefix = "plab",
    command = "p_lib_lab",
    requires = { p_lib = "^1.0" },
    uses = { "dev", "world", "ui", "web", "integrations", "http", "data", "items", "bases", "screens" },
    content = { "self" },
    root = "p_lib_lab/",
    files = { "sh_lab.lua", "sv_lab.lua", "cl_lab.lua", "sh_world.lua", "sv_world.lua", "cl_world.lua", "cl_gallery.lua", "sh_web.lua", "web/*", "cl_web.lua", "sh_packs.lua", "sv_packs.lua", "cl_packs.lua", "tests/*", "bench/*" },
    dropins = { "p_lib_lab_ext/" },
}
