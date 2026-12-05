local DS = {}
PLib.DS = DS

local LRU = {}
LRU.__index = LRU

function DS.LRU(capacity)
    assert(type(capacity) == "number" and capacity >= 1, "DS.LRU(capacity >= 1)")
    local head = {}
    head.next, head.prev = head, head
    return setmetatable({ capacity = capacity, size = 0, map = {}, head = head }, LRU)
end

local function unlink(node)
    node.prev.next = node.next
    node.next.prev = node.prev
end

local function pushFront(self, node)
    local head = self.head
    node.next = head.next
    node.prev = head
    head.next.prev = node
    head.next = node
end

function LRU:Get(key)
    local node = self.map[key]
    if not node then return nil end
    unlink(node)
    pushFront(self, node)
    return node.value
end

function LRU:Peek(key)
    local node = self.map[key]
    return node and node.value
end

function LRU:Has(key)
    return self.map[key] ~= nil
end

function LRU:Set(key, value)
    local node = self.map[key]
    if node then
        node.value = value
        unlink(node)
        pushFront(self, node)
        return
    end
    node = { key = key, value = value }
    self.map[key] = node
    pushFront(self, node)
    self.size = self.size + 1
    if self.size > self.capacity then
        local last = self.head.prev
        unlink(last)
        self.map[last.key] = nil
        self.size = self.size - 1
        return last.key, last.value
    end
end

function LRU:Delete(key)
    local node = self.map[key]
    if not node then return false end
    unlink(node)
    self.map[key] = nil
    self.size = self.size - 1
    return true
end

function LRU:Size() return self.size end

function LRU:Clear()
    self.map = {}
    self.size = 0
    self.head.next, self.head.prev = self.head, self.head
end

function LRU:Keys()
    local out, node = {}, self.head.next
    while node ~= self.head do
        out[#out + 1] = node.key
        node = node.next
    end
    return out
end

local Ring = {}
Ring.__index = Ring

function DS.Ring(capacity)
    assert(type(capacity) == "number" and capacity >= 1, "DS.Ring(capacity >= 1)")
    return setmetatable({ capacity = capacity, items = {}, first = 1, count = 0 }, Ring)
end

function Ring:Push(value)
    local cap = self.capacity
    if self.count < cap then
        self.items[(self.first + self.count - 1) % cap + 1] = value
        self.count = self.count + 1
        return nil
    end
    local dropped = self.items[self.first]
    self.items[self.first] = value
    self.first = self.first % cap + 1
    return dropped
end

function Ring:Get(i)
    if i < 1 or i > self.count then return nil end
    return self.items[(self.first + i - 2) % self.capacity + 1]
end

function Ring:Latest() return self:Get(self.count) end
function Ring:Count() return self.count end

function Ring:Iterate()
    local i = 0
    return function()
        i = i + 1
        if i > self.count then return nil end
        return i, self:Get(i)
    end
end

function Ring:ToList()
    local out = {}
    for i = 1, self.count do out[i] = self:Get(i) end
    return out
end

function Ring:Clear()
    self.items, self.first, self.count = {}, 1, 0
end

local Heap = {}
Heap.__index = Heap

local function less(a, b) return a < b end

function DS.Heap(compare)
    return setmetatable({ items = {}, size = 0, less = compare or less }, Heap)
end

function Heap:Push(value)
    local items, cmp = self.items, self.less
    local i = self.size + 1
    self.size = i
    items[i] = value
    while i > 1 do
        local parent = math.floor(i / 2)
        if not cmp(items[i], items[parent]) then break end
        items[i], items[parent] = items[parent], items[i]
        i = parent
    end
end

function Heap:Pop()
    local size = self.size
    if size == 0 then return nil end
    local items, cmp = self.items, self.less
    local top = items[1]
    items[1] = items[size]
    items[size] = nil
    size = size - 1
    self.size = size
    local i = 1
    while true do
        local l, r, smallest = i * 2, i * 2 + 1, i
        if l <= size and cmp(items[l], items[smallest]) then smallest = l end
        if r <= size and cmp(items[r], items[smallest]) then smallest = r end
        if smallest == i then break end
        items[i], items[smallest] = items[smallest], items[i]
        i = smallest
    end
    return top
end

function Heap:Peek() return self.items[1] end
function Heap:Size() return self.size end
function Heap:Clear() self.items, self.size = {}, 0 end

local Deque = {}
Deque.__index = Deque

function DS.Deque()
    return setmetatable({ items = {}, first = 0, last = -1 }, Deque)
end

function Deque:PushBack(v)
    self.last = self.last + 1
    self.items[self.last] = v
end

function Deque:PushFront(v)
    self.first = self.first - 1
    self.items[self.first] = v
end

function Deque:PopFront()
    if self.first > self.last then return nil end
    local v = self.items[self.first]
    self.items[self.first] = nil
    self.first = self.first + 1
    return v
end

function Deque:PopBack()
    if self.first > self.last then return nil end
    local v = self.items[self.last]
    self.items[self.last] = nil
    self.last = self.last - 1
    return v
end

function Deque:PeekFront() return self.items[self.first] end
function Deque:PeekBack() return self.items[self.last] end
function Deque:Size() return self.last - self.first + 1 end

local Set = {}
Set.__index = Set

function DS.Set(items)
    local s = setmetatable({ items = {}, size = 0 }, Set)
    for _, v in ipairs(items or {}) do s:Add(v) end
    return s
end

function Set:Add(v)
    if self.items[v] then return false end
    self.items[v] = true
    self.size = self.size + 1
    return true
end

function Set:Remove(v)
    if not self.items[v] then return false end
    self.items[v] = nil
    self.size = self.size - 1
    return true
end

function Set:Has(v) return self.items[v] == true end
function Set:Size() return self.size end

function Set:Items()
    local out = {}
    for v in pairs(self.items) do out[#out + 1] = v end
    return out
end

local Pool = {}
Pool.__index = Pool

function DS.Pool(factory, reset, limit)
    assert(type(factory) == "function", "DS.Pool(factory, reset, limit)")
    return setmetatable({ factory = factory, reset = reset, limit = limit or 256, free = {}, count = 0 }, Pool)
end

function Pool:Acquire()
    local n = self.count
    if n == 0 then return self.factory() end
    local obj = self.free[n]
    self.free[n] = nil
    self.count = n - 1
    return obj
end

function Pool:Release(obj)
    if self.count >= self.limit then return end
    if self.reset then self.reset(obj) end
    self.count = self.count + 1
    self.free[self.count] = obj
end

function Pool:Size() return self.count end
