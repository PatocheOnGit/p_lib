local Content = { items = {} }
PLib.Content = Content

local PROBE = "lua/autorun/p_lib_init.lua"

function Content.DetectWorkshopId(probe)
    for _, addon in ipairs(engine.GetAddons()) do
        if addon.mounted and addon.wsid and tostring(addon.wsid) ~= "0" and file.Exists(probe, addon.title) then
            return tostring(addon.wsid)
        end
    end
end

function Content.AddWorkshop(id, source)
    id = tostring(id or "")
    if not string.find(id, "^%d+$") or #id > 20 then
        PLib.Log.Warn("ignoring invalid Workshop id %q from %s", id, tostring(source))
        return false
    end
    if Content.items[id] then return true end
    Content.items[id] = source
    resource.AddWorkshop(id)
    return true
end

function Content.Mount()
    if PLib.Config.Get("p_lib.contentDelivery") ~= "workshop" then return end
    local id = PLib.Config.Get("p_lib.workshopId")
    if id == "" then id = Content.DetectWorkshopId(PROBE) end
    if id then Content.AddWorkshop(id, "p_lib") end
    for _, addon in ipairs(PLib.Addons.list) do
        if addon.state == "loaded" then
            for _, item in ipairs(addon.manifest.content or {}) do
                -- "self": the addon ships its own assets in its Workshop item, found through its manifest.
                if item == "self" then
                    local own = Content.DetectWorkshopId("lua/p_lib_addons/" .. addon.id .. ".lua")
                    if own then Content.AddWorkshop(own, addon.id) end
                else
                    Content.AddWorkshop(item, addon.id)
                end
            end
        end
    end
end
