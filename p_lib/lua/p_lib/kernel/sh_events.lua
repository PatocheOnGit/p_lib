local Events = {}
PLib.Events = Events

local Emitter = {}
Emitter.__index = Emitter

local SWEEP_EVERY = 64

function Events.New()
    return setmetatable({ listeners = {}, added = {} }, Emitter)
end

local function sweep(bucket)
    for owner in pairs(bucket) do
        if type(owner) ~= "string" and not IsValid(owner) then bucket[owner] = nil end
    end
end

function Emitter:On(event, owner, fn)
    assert(owner ~= nil and type(fn) == "function", "Emitter:On(event, owner, fn)")
    local bucket = self.listeners[event]
    if not bucket then
        bucket = {}
        self.listeners[event] = bucket
    end
    bucket[owner] = fn
    self.added = self.added or {}
    local added = (self.added[event] or 0) + 1
    if added >= SWEEP_EVERY then
        added = 0
        sweep(bucket)
    end
    self.added[event] = added
end

function Emitter:Off(event, owner)
    local bucket = self.listeners[event]
    if bucket then bucket[owner] = nil end
end

function Emitter:Has(event)
    local bucket = self.listeners[event]
    return bucket ~= nil and next(bucket) ~= nil
end

function Emitter:Emit(event, ...)
    local bucket = self.listeners[event]
    if not bucket then return end
    -- a handler can add listeners, never walk the live table
    local owners, n = {}, 0
    for owner in pairs(bucket) do
        n = n + 1
        owners[n] = owner
    end
    for i = 1, n do
        local owner = owners[i]
        local fn = bucket[owner]
        if fn then
            local ok, err
            if type(owner) == "string" then
                ok, err = xpcall(fn, debug.traceback, ...)
            elseif IsValid(owner) then
                ok, err = xpcall(fn, debug.traceback, owner, ...)
            else
                bucket[owner] = nil
                ok = true
            end
            if not ok then PLib.Log.Error("listener %s of %s failed: %s", tostring(owner), tostring(event), tostring(err)) end
        end
    end
end

local global = Events.New()
Events.global = global

function PLib.On(event, owner, fn) global:On(event, owner, fn) end
function PLib.Off(event, owner) global:Off(event, owner) end
function PLib.Emit(event, ...) global:Emit(event, ...) end
