local Items = PLib.Items
local Async, Config, Storage, Net, Util = PLib.Async, PLib.Config, PLib.Storage, PLib.Net, PLib.Util
local S = PLib.Self

local TABLE = "p_lib_inventories"
local KEY_PATTERN = "^[%w_%.:]+$"
local SAVE_DELAY = 2

Items.inventories = Items.inventories or {}
Items.viewers = Items.viewers or {}
Items.loading = Items.loading or {}

S.Storage.Define("inventories", {
    columns = {
        { "key", "text", primary = true, size = 64 },
        { "data", "text", long = true },
        { "updated", "integer", default = 0 },
    },
})

local function timerName(kind, key)
    return "PLib.Items." .. kind .. "." .. key
end

function Items.Save(inv, cb)
    timer.Remove(timerName("Save", inv.key))
    local text = util.TableToJSON(inv:Serialize())
    Storage.Upsert(TABLE, { key = inv.key, data = text, updated = os.time() }, { "key" }, cb)
end

function Items.Sync(inv)
    local viewers = Items.viewers[inv.key]
    if not viewers then return end
    local list = {}
    for ply in pairs(viewers) do
        if IsValid(ply) then list[#list + 1] = ply else viewers[ply] = nil end
    end
    if #list > 0 then Net.Send("p_lib.items.sync", { key = inv.key, inv = inv:Serialize() }, list) end
end

local function onChanged(inv)
    timer.Create(timerName("Save", inv.key), SAVE_DELAY, 1, function() Items.Save(inv) end)
    if not inv.syncQueued then
        inv.syncQueued = true
        timer.Simple(0, function()
            inv.syncQueued = false
            Items.Sync(inv)
        end)
    end
    Util.RunHook("PLib.Items.Changed", inv)
end

function Items.Open(key, opts)
    assert(type(key) == "string" and string.find(key, KEY_PATTERN) and #key <= 64, "Items.Open: invalid key")
    local existing = Items.inventories[key]
    if existing then return Async.Resolve(existing) end
    if Items.loading[key] then return Items.loading[key] end
    opts = opts or {}
    local promise = Async.Promise(function(resolve, reject)
        Storage.First(TABLE, { key = key }, function(row, err)
            if err then return reject(err) end
            local inv = Items.inventories[key]
            if not inv then
                inv = Items.Inventory({ key = key, slots = opts.slots, maxWeight = opts.maxWeight })
                local saved = row and util.JSONToTable(row.data or "")
                if saved then
                    local dropped = inv:Load(saved)
                    if dropped > 0 then PLib.Log.Warn("inventory %s: %d unknown or invalid stack(s) dropped", key, dropped) end
                end
                inv.OnChanged = onChanged
                Items.inventories[key] = inv
            end
            resolve(inv)
        end)
    end)
    if promise:IsPending() then
        Items.loading[key] = promise
        promise:Finally(function()
            if Items.loading[key] == promise then Items.loading[key] = nil end
        end)
    end
    return promise
end

function Items.Close(key, save)
    local inv = Items.inventories[key]
    if not inv then return end
    if save ~= false then Items.Save(inv) end
    Items.inventories[key] = nil
    Items.viewers[key] = nil
    timer.Remove(timerName("Save", key))
end

function Items.Watch(inv, ply)
    Items.viewers[inv.key] = Items.viewers[inv.key] or {}
    Items.viewers[inv.key][ply] = true
    Net.Send("p_lib.items.sync", { key = inv.key, inv = inv:Serialize() }, ply)
end

function Items.Unwatch(inv, ply)
    local viewers = Items.viewers[inv.key]
    if viewers then viewers[ply] = nil end
end

function Items.PlayerKey(ply)
    return "player:" .. (ply:SteamID64() or ("bot" .. ply:UserID()))
end

function Items.ForPlayer(ply)
    return Items.Open(Items.PlayerKey(ply), {
        slots = Config.Get("p_lib.itemsSlots"),
        maxWeight = Config.Get("p_lib.itemsMaxWeight"),
    }):Then(function(inv)
        inv.owner = ply
        if IsValid(ply) then Items.Watch(inv, ply) end
        return inv
    end)
end

function Items.Of(ply)
    return Items.inventories[Items.PlayerKey(ply)]
end

function Items.EnablePlayerInventories()
    if Items.playerInventories then return end
    Items.playerInventories = true
    hook.Add("PLib.PlayerReady", "PLib.Items", function(ply) Items.ForPlayer(ply) end)
    for _, ply in ipairs(player.GetAll()) do
        if PLib.Sync.IsReady(ply) then Items.ForPlayer(ply) end
    end
end

hook.Add("PlayerDisconnected", "PLib.Items", function(ply)
    local key = Items.PlayerKey(ply)
    if Items.inventories[key] then Items.Close(key) end
end)

hook.Add("ShutDown", "PLib.Items", function()
    Storage.Batch(function()
        for _, inv in pairs(Items.inventories) do Items.Save(inv) end
    end)
end)

local ACTIONS = {}

function ACTIONS.move(ply, inv, data)
    return inv:Move(data.slot, data.to, data.count > 0 and data.count or nil)
end

function ACTIONS.use(ply, inv, data)
    local stack = inv.items[data.slot]
    local def = stack and Items.defs[stack.id]
    if not def or type(def.Use) ~= "function" then return false end
    if Util.RunHook("PLib.Items.CanUse", ply, inv, data.slot, stack) == false then return false end
    local ok, consumed = xpcall(def.Use, debug.traceback, ply, stack, inv, data.slot)
    if not ok then
        PLib.Log.Error("item %s use failed: %s", stack.id, tostring(consumed))
        return false
    end
    if consumed ~= false and inv.items[data.slot] == stack then inv:RemoveAt(data.slot, 1) end
    return true
end

function ACTIONS.destroy(ply, inv, data)
    local stack = inv.items[data.slot]
    local def = stack and Items.defs[stack.id]
    if not def or def.noDestroy then return false end
    if Util.RunHook("PLib.Items.CanDestroy", ply, inv, data.slot, stack) == false then return false end
    return inv:RemoveAt(data.slot, data.count > 0 and data.count or stack.count) > 0
end

Net.Answer("p_lib.items.action", function(ply, data)
    local inv = Items.Of(ply)
    if not inv then return false, "p_lib.items.not_ready" end
    local fn = ACTIONS[data.action]
    if not fn or data.slot < 1 or data.slot > inv.slots or data.to > inv.slots then return false, "p_lib.items.refused" end
    if fn(ply, inv, data) then return true end
    return false, "p_lib.items.refused"
end)

PLib.Addons.Extend(function(A)
    A.Items.Open = function(name, opts) return Items.Open(A.id .. ":" .. name, opts) end
    A.Items.ForPlayer = Items.ForPlayer
    A.Items.Of = Items.Of
end)
