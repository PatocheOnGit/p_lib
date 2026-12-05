local Integrations = PLib.Integrations or { adapters = {}, order = {} }
PLib.Integrations = Integrations

local Capabilities = PLib.Capabilities
local S = PLib.Self

S.Config.Define("integrationsDisabled", {
    category = "integrations",
    type = "list",
    of = { type = "string", maxLength = 32, pattern = "^[%w_%-]+$" },
    maxItems = 32,
    default = {},
    replicated = true,
})

S.Config.OnChanged("integrationsDisabled", "PLib.Integrations", function() Capabilities.Refresh() end)

function Integrations.Enabled(id)
    for _, disabled in ipairs(S.Config.Get("integrationsDisabled")) do
        if disabled == id then return false end
    end
    return true
end

function Integrations.Call(target, method, ...)
    local fn = target and target[method]
    if type(fn) ~= "function" then return nil end
    return fn(target, ...)
end

function Integrations.Add(id, def)
    assert(type(id) == "string" and string.find(id, "^[%w_%-]+$"), "Integrations.Add: invalid id")
    assert(type(def) == "table" and type(def.detect) == "function" and type(def.provides) == "table", "Integrations.Add: detect and provides required")
    if not Integrations.adapters[id] then Integrations.order[#Integrations.order + 1] = id end
    Integrations.adapters[id] = def
    local function detect()
        if not Integrations.Enabled(id) then return false end
        local ok, present = pcall(def.detect)
        return ok and present == true
    end
    for name, impl in pairs(def.provides) do
        impl.priority = impl.priority or def.priority or 0
        impl.detect = detect
        Capabilities.Provide(name, id, impl)
    end
end

function Integrations.IsActive(id)
    local def = Integrations.adapters[id]
    if not def or not Integrations.Enabled(id) then return false end
    local ok, present = pcall(def.detect)
    return ok and present == true
end

function Integrations.Status()
    local out = {}
    for _, id in ipairs(Integrations.order) do
        local caps = {}
        for name in pairs(Integrations.adapters[id].provides) do caps[#caps + 1] = name end
        table.sort(caps)
        out[#out + 1] = { id = id, active = Integrations.IsActive(id), enabled = Integrations.Enabled(id), provides = caps }
    end
    return out
end

PLib.Capability = Capabilities.For

S.Commands.Add("integrations", {
    privilege = "status",
    help = "commands.help.integrations",
    run = function(ctx)
        for _, entry in ipairs(Integrations.Status()) do
            ctx:Print(string.format("  %-14s %-9s %s", entry.id, entry.active and "active" or (entry.enabled and "absent" or "disabled"), table.concat(entry.provides, ", ")))
        end
    end,
})
