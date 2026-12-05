local Items = PLib.Items
local Net, Util = PLib.Net, PLib.Util

Items.mirrors = Items.mirrors or {}

Net.Receive("p_lib.items.sync", function(data)
    if type(data.inv) ~= "table" then return end
    local inv = Items.mirrors[data.key]
    if not inv then
        inv = Items.Inventory({ key = data.key, slots = tonumber(data.inv.slots) or 1, maxWeight = tonumber(data.inv.maxWeight) or 0 })
        Items.mirrors[data.key] = inv
    end
    inv.slots = math.floor(math.Clamp(tonumber(data.inv.slots) or inv.slots, 1, 256))
    inv.maxWeight = tonumber(data.inv.maxWeight) or inv.maxWeight
    inv:Load(data.inv)
    Util.RunHook("PLib.Items.Synced", inv)
end)

function Items.Mine()
    local ply = LocalPlayer()
    if not IsValid(ply) then return nil end
    return Items.mirrors["player:" .. (ply:SteamID64() or ("bot" .. ply:UserID()))]
end

function Items.Action(action, slot, to, count)
    return PLib.Net.RequestAsync("p_lib.items.action", { action = action, slot = slot or 0, to = to or 0, count = count or 0 })
end

local function nameArgs(entry)
    local args = { n = entry.count }
    if type(entry.data) == "table" then
        for k, v in pairs(entry.data) do if args[k] == nil then args[k] = v end end
    end
    return args
end

function Items.Describe(inv)
    local list = {}
    for _, entry in ipairs(inv and inv:List() or {}) do
        local def = Items.defs[entry.id]
        list[#list + 1] = {
            slot = entry.slot,
            id = entry.id,
            count = entry.count,
            name = Items.Name(entry.id, nameArgs(entry)),
            icon = def and def.icon or "question",
            usable = def ~= nil and def.usable == true,
            stack = def and def.stack or 1,
            weight = def and def.weight or 0,
            data = entry.data,
        }
    end
    return list
end

PLib.Addons.Extend(function(A)
    A.Items.Mine = Items.Mine
    A.Items.Action = Items.Action
end)
