local Capabilities = { providers = {} }
PLib.Capabilities = Capabilities

local NAME_PATTERN = "^[%a][%w_]*$"

function Capabilities.Provide(name, id, provider)
    assert(type(name) == "string" and string.find(name, NAME_PATTERN), "Capabilities.Provide: invalid capability name")
    assert(type(id) == "string" and type(provider) == "table", "Capabilities.Provide(name, id, provider)")
    local list = Capabilities.providers[name]
    if not list then
        list = {}
        Capabilities.providers[name] = list
    end
    provider.id = id
    provider.priority = provider.priority or 0
    for i, existing in ipairs(list) do
        if existing.id == id then
            list[i] = provider
            Capabilities.Refresh()
            return provider
        end
    end
    list[#list + 1] = provider
    table.sort(list, function(a, b) return a.priority > b.priority end)
    Capabilities.Refresh()
    return provider
end

local known = setmetatable({}, { __mode = "k" })

local function available(provider)
    if not provider.detect then return true end
    local cached = known[provider]
    if cached ~= nil then return cached end
    local ok, result = pcall(provider.detect)
    cached = ok and result == true
    known[provider] = cached
    return cached
end

function Capabilities.Get(name)
    Capabilities.cache = Capabilities.cache or {}
    local cached = Capabilities.cache[name]
    if cached ~= nil then return cached or nil end
    for _, provider in ipairs(Capabilities.providers[name] or {}) do
        if available(provider) then
            Capabilities.cache[name] = provider
            return provider
        end
    end
    Capabilities.cache[name] = false
    return nil
end

function Capabilities.For(name, subject, method)
    for _, provider in ipairs(Capabilities.providers[name] or {}) do
        if available(provider) and (not method or type(provider[method]) == "function") then
            local handles = provider.Handles
            if not handles then return provider end
            local ok, yes = pcall(handles, subject)
            if ok and yes then return provider end
        end
    end
end

function Capabilities.Has(name)
    return Capabilities.Get(name) ~= nil
end

function Capabilities.List(name)
    local out = {}
    for _, provider in ipairs(Capabilities.providers[name] or {}) do
        out[#out + 1] = { id = provider.id, priority = provider.priority, available = available(provider) }
    end
    return out
end

function Capabilities.Refresh()
    Capabilities.cache = nil
    known = setmetatable({}, { __mode = "k" })
end

hook.Add("InitPostEntity", "PLib.Capabilities", Capabilities.Refresh)
