local Items = PLib.Items or { defs = {}, order = {} }
PLib.Items = Items

local Schema, Util = PLib.Schema, PLib.Util
local S = PLib.Self

local ID_PATTERN = "^[%a][%w_%.]*$"
local MAX_SLOTS = 256
local MAX_STACK = 100000

S.Config.Define("itemsSlots", { category = "items", type = "int", default = 24, min = 1, max = MAX_SLOTS, replicated = true })
S.Config.Define("itemsMaxWeight", { category = "items", type = "number", default = 50, min = 0, max = 100000, replicated = true })

function Items.Register(id, def)
    assert(type(id) == "string" and string.find(id, ID_PATTERN) and #id <= 64, "Items.Register: invalid id")
    assert(type(def) == "table", "Items.Register: definition required")
    def.id = id
    def.stack = math.floor(math.Clamp(tonumber(def.stack) or 1, 1, MAX_STACK))
    def.weight = math.max(0, tonumber(def.weight) or 0)
    def.icon = def.icon or "briefcase"
    def.name = def.name or id
    if def.usable == nil then def.usable = type(def.Use) == "function" end
    if def.data ~= nil then Schema.Validate(def.data, "item " .. id .. " data") end
    if not Items.defs[id] then Items.order[#Items.order + 1] = id end
    Items.defs[id] = def
    return def
end

function Items.Get(id)
    return Items.defs[id]
end

function Items.Name(id, args)
    local def = Items.defs[id]
    if not def then return tostring(id) end
    local ns, key = string.match(def.name, "^([%w_]+)%.(.+)$")
    if ns and PLib.I18n then return PLib.I18n.T(ns, key, args) end
    return def.name
end

local function sameData(a, b)
    if a == nil and b == nil then return true end
    return Util.Equal(a, b)
end

local Inventory = {}
Inventory.__index = Inventory
Items.InventoryMeta = Inventory

function Items.Inventory(opts)
    opts = opts or {}
    return setmetatable({
        key = opts.key,
        slots = math.floor(math.Clamp(opts.slots or 24, 1, MAX_SLOTS)),
        maxWeight = opts.maxWeight or 0,
        items = {},
        revision = 0,
    }, Inventory)
end

function Inventory:Weight()
    local total = 0
    for _, stack in pairs(self.items) do
        local def = Items.defs[stack.id]
        if def then total = total + def.weight * stack.count end
    end
    return total
end

function Inventory:Count(id)
    local total = 0
    for _, stack in pairs(self.items) do
        if stack.id == id then total = total + stack.count end
    end
    return total
end

function Inventory:Has(id, count)
    return self:Count(id) >= (count or 1)
end

function Inventory:FreeSlots()
    local used = 0
    for _ in pairs(self.items) do used = used + 1 end
    return self.slots - used
end

local function weightRoom(self, def)
    if self.maxWeight <= 0 or def.weight <= 0 then return math.huge end
    return math.floor((self.maxWeight - self:Weight()) / def.weight + 1e-9)
end

function Inventory:Room(id, data)
    local def = Items.defs[id]
    if not def then return 0 end
    local room = 0
    for slot = 1, self.slots do
        local stack = self.items[slot]
        if not stack then
            room = room + def.stack
        elseif stack.id == id and sameData(stack.data, data) then
            room = room + def.stack - stack.count
        end
    end
    return math.max(0, math.min(room, weightRoom(self, def)))
end

function Inventory:Changed()
    self.revision = self.revision + 1
    if self.OnChanged then self:OnChanged() end
end

function Inventory:Add(id, count, data)
    local def = Items.defs[id]
    count = math.floor(tonumber(count) or 1)
    if not def or count < 1 then return 0, "invalid" end
    if data ~= nil then
        if not def.data then return 0, "invalid data" end
        local ok, clean = Schema.Check(def.data, data)
        if not ok then return 0, "invalid data" end
        data = clean
    end
    local left = math.min(count, weightRoom(self, def))
    local added = 0
    for slot = 1, self.slots do
        local stack = self.items[slot]
        if left <= 0 then break end
        if stack and stack.id == id and sameData(stack.data, data) and stack.count < def.stack then
            local n = math.min(left, def.stack - stack.count)
            stack.count = stack.count + n
            left, added = left - n, added + n
        end
    end
    for slot = 1, self.slots do
        if left <= 0 then break end
        if not self.items[slot] then
            local n = math.min(left, def.stack)
            self.items[slot] = { id = id, count = n, data = data and Util.Copy(data) or nil }
            left, added = left - n, added + n
        end
    end
    if added > 0 then self:Changed() end
    return added, added < count and "full" or nil
end

function Inventory:RemoveAt(slot, count)
    local stack = self.items[slot]
    if not stack then return 0 end
    count = math.min(stack.count, math.floor(tonumber(count) or stack.count))
    if count < 1 then return 0 end
    stack.count = stack.count - count
    if stack.count <= 0 then self.items[slot] = nil end
    self:Changed()
    return count
end

function Inventory:Remove(id, count)
    count = math.floor(tonumber(count) or 1)
    if count < 1 or self:Count(id) < count then return 0 end
    local left = count
    for slot = self.slots, 1, -1 do
        local stack = self.items[slot]
        if left <= 0 then break end
        if stack and stack.id == id then
            local n = math.min(left, stack.count)
            stack.count = stack.count - n
            if stack.count <= 0 then self.items[slot] = nil end
            left = left - n
        end
    end
    self:Changed()
    return count
end

function Inventory:Move(from, to, count)
    if from == to or not self.items[from] or to < 1 or to > self.slots or from < 1 or from > self.slots then return false end
    local source, target = self.items[from], self.items[to]
    local def = Items.defs[source.id]
    count = math.min(source.count, math.floor(tonumber(count) or source.count))
    if count < 1 then return false end
    if not target then
        if count == source.count then
            self.items[to], self.items[from] = source, nil
        else
            source.count = source.count - count
            self.items[to] = { id = source.id, count = count, data = source.data and Util.Copy(source.data) or nil }
        end
    elseif target.id == source.id and sameData(target.data, source.data) then
        local n = math.min(count, def.stack - target.count)
        if n < 1 then return false end
        target.count = target.count + n
        source.count = source.count - n
        if source.count <= 0 then self.items[from] = nil end
    elseif count == source.count then
        self.items[to], self.items[from] = source, target
    else
        return false
    end
    self:Changed()
    return true
end

function Inventory:Serialize()
    local out = {}
    for slot, stack in pairs(self.items) do
        out[#out + 1] = { s = slot, id = stack.id, n = stack.count, d = stack.data }
    end
    table.sort(out, function(a, b) return a.s < b.s end)
    return { slots = self.slots, maxWeight = self.maxWeight, items = out, rev = self.revision }
end

-- Loads saved or received content, dropping anything that no longer fits the definitions.
function Inventory:Load(data)
    self.items = {}
    if type(data) ~= "table" or type(data.items) ~= "table" then return 0 end
    local dropped = 0
    for _, entry in ipairs(data.items) do
        local def = type(entry) == "table" and Items.defs[entry.id]
        local slot, count = tonumber(entry.s), tonumber(entry.n)
        local valid = def and slot and count and slot % 1 == 0 and slot >= 1 and slot <= self.slots and not self.items[slot]
            and count % 1 == 0 and count >= 1 and count <= def.stack
        local stackData = entry.d
        if valid and stackData ~= nil then
            if def.data then
                local ok, clean = Schema.Check(def.data, stackData)
                valid, stackData = ok, clean
            else
                valid = false
            end
        end
        if valid then
            self.items[slot] = { id = entry.id, count = count, data = stackData }
        else
            dropped = dropped + 1
        end
    end
    self.revision = tonumber(data.rev) or self.revision
    return dropped
end

function Inventory:List()
    local out = {}
    for slot = 1, self.slots do
        local stack = self.items[slot]
        if stack then out[#out + 1] = { slot = slot, id = stack.id, count = stack.count, data = stack.data } end
    end
    return out
end

PLib.Addons.Extend(function(A)
    A.Items = {
        Register = function(name, def) return Items.Register(A.id .. "." .. name, def) end,
        Get = function(name) return Items.defs[A.id .. "." .. name] end,
        Id = function(name) return A.id .. "." .. name end,
    }
end)

PLib.Net.Register("p_lib.items.sync", {
    dir = "toClient",
    fields = { { "key", "str", 64 }, { "inv", "json" } },
})

PLib.Net.RegisterRequest("p_lib.items.action", {
    rate = { 10, 5 },
    fields = {
        { "action", "str", 16 },
        { "slot", "u16" },
        { "to", "u16" },
        { "count", "u32" },
    },
})
