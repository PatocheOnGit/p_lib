local Web = PLib.Web

local ID_PATTERN = "^[%a][%w_%.@%-]*$"

local function entry(id, count, hash)
    local bundle = Web.bundles[id]
    if not bundle or bundle.hash ~= hash or bundle.count ~= count then
        bundle = { id = id, count = count, hash = hash, parts = {}, received = 0 }
        Web.bundles[id] = bundle
    end
    return bundle
end

function Web.AddChunk(id, index, count, hash, text)
    assert(type(id) == "string" and string.find(id, ID_PATTERN), "Web.AddChunk: invalid bundle id")
    assert(type(index) == "number" and type(count) == "number" and index >= 1 and index <= count, "Web.AddChunk: invalid index")
    local bundle = entry(id, count, hash)
    if not bundle.parts[index] then bundle.received = bundle.received + 1 end
    bundle.parts[index] = text
    bundle.text = nil
end

function Web.Bundle(id)
    local bundle = Web.bundles[id]
    if not bundle or bundle.received < bundle.count then return nil end
    if not bundle.text then bundle.text = table.concat(bundle.parts) end
    return bundle.text, bundle.hash
end

function Web.HasBundle(id)
    return Web.Bundle(id) ~= nil
end

function Web.RegisterApp(id, spec)
    assert(type(id) == "string" and string.find(id, ID_PATTERN), "Web.RegisterApp: invalid app id")
    spec = spec or {}
    spec.id = id
    spec.bundle = spec.bundle or id
    spec.namespaces = spec.namespaces or {}
    Web.apps[id] = spec
    return spec
end
