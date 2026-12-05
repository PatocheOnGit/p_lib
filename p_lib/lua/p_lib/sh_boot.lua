local ROOT = "p_lib/"
local started = SysTime()

local CORE = {
    "kernel/sh_util.lua",
    "kernel/sh_log.lua",
    "kernel/sh_version.lua",
    "kernel/sh_events.lua",
    "kernel/sh_ratelimit.lua",
    "kit/sh_math.lua",
    "kit/sh_ds.lua",
    "kit/sh_text.lua",
    "kit/sh_random.lua",
    "kit/sh_serialize.lua",
    "kit/sh_color.lua",
    "kit/sh_geom.lua",
    "kit/sh_vec.lua",
    "kit/sh_progression.lua",
    "kit/sh_async.lua",
    "core/sh_schema.lua",
    "core/sh_i18n.lua",
    "lang/*",
    "kit/sh_time.lua",
    "kit/sh_format.lua",
    "core/sh_config.lua",
    "core/sh_perm.lua",
    "core/sh_net.lua",
    "core/sh_rpc.lua",
    "core/sh_stream.lua",
    "core/storage/sv_storage.lua",
    "core/storage/sv_sql.lua",
    "core/storage/sv_sqlite.lua",
    "core/storage/sv_mysql.lua",
    "core/storage/sv_memory.lua",
    "core/storage/sv_init.lua",
    "core/sh_sync.lua",
    "core/sv_config.lua",
    "core/cl_config.lua",
    "core/sh_commands.lua",
    "core/sh_scheduler.lua",
    "core/sh_capabilities.lua",
    "core/sv_content.lua",
    "core/sh_addons.lua",
    "sh_settings.lua",
}

local MODULES = {
    dev = { "dev/sh_test.lua", "dev/sh_bench.lua" },
    ui = {
        "ui/sh_ui.lua",
        "ui/cl_scale.lua",
        "ui/cl_theme.lua",
        "ui/cl_fonts.lua",
        "ui/cl_icon_manifest.lua",
        "ui/cl_icons.lua",
        "ui/cl_shapes.lua",
        "ui/cl_draw.lua",
        "ui/cl_anim.lua",
        "ui/cl_layout.lua",
        "ui/components/*",
        "ui/cl_derma.lua",
        "ui/cl_hub.lua",
        "ui/cl_palette.lua",
    },
    world = {
        "world/sh_trace.lua",
        "world/sh_spatial.lua",
        "world/sh_zones.lua",
        "world/sh_entities.lua",
        "world/sh_state.lua",
        "world/sh_players.lua",
        "world/sh_input.lua",
        "world/sh_clock.lua",
        "world/sh_chat.lua",
        "world/sh_audio.lua",
        "world/sh_diag.lua",
        "world/sh_world3d.lua",
        "world/sh_camera.lua",
        "world/cl_effects.lua",
    },
    web = {
        "web/sh_web.lua",
        "web/cl_bundles.lua",
        "web/cl_host.lua",
        "web/cl_portals.lua",
        "web/cl_window.lua",
        "web/bundles/*",
    },
    integrations = {
        "packs/integrations/sh_integrations.lua",
        "packs/integrations/sh_roleplay.lua",
        "packs/integrations/sh_vehicles.lua",
        "packs/integrations/sh_admin.lua",
    },
    http = { "packs/http/sh_http.lua", "packs/http/sv_http.lua", "packs/http/cl_images.lua" },
    data = { "packs/data/sh_files.lua", "packs/data/sv_data.lua" },
    items = { "packs/items/sh_items.lua", "packs/items/sv_items.lua", "packs/items/cl_items.lua" },
    bases = { "packs/bases/sh_bases.lua" },
    screens = { "packs/screens/sh_screens.lua", "packs/screens/cl_screens.lua" },
}

-- Modules that need another module: loading the first one loads the second one too.
local NEEDS = { screens = { "web" } }
local ORDER = { "dev", "ui", "web", "world", "integrations", "http", "data", "items", "bases", "screens" }
for name in pairs(MODULES) do
    local listed = false
    for _, other in ipairs(ORDER) do listed = listed or other == name end
    assert(listed, "module " .. name .. " is missing from the load order")
end

local BUILTIN = { kernel = true, kit = true, core = true, config = true, i18n = true, net = true, storage = true, commands = true, scheduler = true, capabilities = true }

PLib.Modules = MODULES

-- Release builds bundle the Lua of p_lib and of its addons into a few files (tools/package.lua):
-- every file costs about 2.5 ms to send and 2.5 ms to compile on a server, whatever its size.
-- Development copies keep loose files and never contain bundles.
local Packed = { files = {}, index = {}, builds = {} }
PLib.Packed = Packed

function Packed.Add(addon, build, path, fn)
    Packed.builds[addon] = Packed.builds[addon] or {}
    Packed.builds[addon][build] = true
    Packed.files[path] = fn
    local folder, name = string.match(path, "^(.*/)([^/]+)$")
    Packed.index[folder] = Packed.index[folder] or {}
    table.insert(Packed.index[folder], name)
end

local bundles = file.Find("p_lib_packed/*.lua", "LUA")
table.sort(bundles)
for _, name in ipairs(bundles) do
    local path = "p_lib_packed/" .. name
    if SERVER and not string.find(name, "_sv_%d+%.lua$") then AddCSLuaFile(path) end
    local fn = CompileFile and CompileFile(path)
    if type(fn) == "function" then fn() else include(path) end
end
for _, list in pairs(Packed.index) do table.sort(list) end
local bundlesMs = (SysTime() - started) * 1000

local function realm(path)
    return string.sub(string.match(path, "([^/]+)$"), 1, 3)
end

-- include() prints runtime errors and carries on, so the loader compiles and calls files itself
-- to notice failures. Clients fall back to include() if CompileFile cannot read a sent file.
local function run(path)
    local packed = Packed.files[path]
    if packed then return packed() end
    local fn = CompileFile and CompileFile(path)
    if type(fn) == "function" then return fn() end
    if SERVER then error("could not compile " .. path, 0) end
    return include(path)
end

local timings = { files = {}, phases = {} }

local function send(path)
    if SERVER and not Packed.files[path] then AddCSLuaFile(path) end
end

local function loadFileRaw(path)
    local kind = realm(path)
    if kind == "sv_" then
        if SERVER then return run(path) end
    elseif kind == "cl_" then
        if SERVER then send(path) else return run(path) end
    else
        send(path)
        return run(path)
    end
end

local function loadFile(path)
    local t0 = SysTime()
    local results = { pcall(loadFileRaw, path) }
    timings.files[#timings.files + 1] = { path = path, ms = (SysTime() - t0) * 1000 }
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

local phaseStart = SysTime()
timings.phases[1] = { name = "bundles (" .. #bundles .. ")", ms = bundlesMs }
local function phase(name)
    local now = SysTime()
    timings.phases[#timings.phases + 1] = { name = name, ms = (now - phaseStart) * 1000 }
    phaseStart = now
end

local function expand(root, entry)
    local folder = string.match(entry, "^(.-)%*$")
    if not folder then return { root .. entry } end
    local found = Packed.index[root .. folder] or file.Find(root .. folder .. "*.lua", "LUA")
    table.sort(found)
    local out = {}
    for i, name in ipairs(found) do out[i] = root .. folder .. name end
    return out
end

local function loadLang(folder, namespace)
    for _, path in ipairs(expand(folder, "*")) do
        send(path)
        local ok, phrases = pcall(run, path)
        local code = string.match(path, "([^/]+)%.lua$")
        if ok and type(phrases) == "table" then
            PLib.I18n.Add(code, phrases, namespace)
        else
            ErrorNoHalt("[p_lib] language file " .. path .. " failed: " .. tostring(phrases) .. "\n")
        end
    end
end

PLib.Loader = { File = loadFile, Expand = expand, Lang = loadLang, Run = run, Send = send, timings = timings, Phase = phase }

local failures = 0

for _, entry in ipairs(CORE) do
    if entry == "lang/*" then
        loadLang(ROOT .. "lang/", "p_lib")
    else
        for _, path in ipairs(expand(ROOT, entry)) do
            local ok, err = pcall(loadFile, path)
            if not ok then
                failures = failures + 1
                ErrorNoHalt("[p_lib] failed to load " .. path .. ": " .. tostring(err) .. "\n")
            end
        end
    end
end
phase("core")

local known = {}
for name in pairs(BUILTIN) do known[name] = true end
for name in pairs(MODULES) do known[name] = true end

PLib.Addons.Discover(known)
phase("discover")

local wanted = PLib.Addons.Uses()
for name in pairs(PLib.Util.Copy(wanted)) do
    for _, dep in ipairs(NEEDS[name] or {}) do wanted[dep] = true end
end

PLib.LoadedModules = {}
for _, name in ipairs(ORDER) do
    if wanted[name] and MODULES[name] then
        PLib.LoadedModules[name] = true
        for _, relative in ipairs(MODULES[name]) do
            for _, path in ipairs(expand(ROOT, relative)) do
                local ok, err = pcall(loadFile, path)
                if not ok then ErrorNoHalt("[p_lib] module " .. name .. " failed: " .. tostring(err) .. "\n") end
            end
        end
        phase("module " .. name)
    end
end

PLib.Addons.LoadAll(PLib.Loader)
phase("addons")

-- Two copies of an addon (Workshop + addons folder, or two releases) mix files and break in random ways.
for addon, set in pairs(Packed.builds) do
    local list = {}
    for build in pairs(set) do list[#list + 1] = build end
    table.sort(list)
    if #list > 1 then
        PLib.Addons.Problem(addon, "several builds are installed at the same time (" .. table.concat(list, ", ") .. "): keep only one copy")
    end
end
if Packed.builds.p_lib and file.Exists("p_lib/kernel/sh_util.lua", "LUA") then
    PLib.Addons.Problem("p_lib", "a release build and a development copy of p_lib are both installed: keep only one")
end
PLib.Build = Packed.builds.p_lib and next(Packed.builds.p_lib) or "dev"

local function ready()
    local loaded = 0
    for _, entry in ipairs(PLib.Addons.list) do
        if entry.state == "loaded" then loaded = loaded + 1 end
    end
    timings.total = (SysTime() - started) * 1000
    PLib.Log.Info("v%s loaded in %.1f ms (%d addon%s%s)", PLib.VERSION, timings.total, loaded, loaded == 1 and "" or "s",
        (failures + #PLib.Addons.problems) > 0 and (", " .. (failures + #PLib.Addons.problems) .. " problem(s): see p_lib status") or "")
    PLib.Ready = true
    PLib.Util.RunHook("PLib.Ready")
end

if SERVER then
    PLib.Config.Load(function()
        phase("config")
        PLib.Content.Mount()
        phase("content")
        ready()
    end)
else
    ready()
end
