local Events = {}
PLib.Events = Events

local Emitter = {}
Emitter.__index = Emitter

function Events.New()
    return setmetatable({ listeners = {} }, Emitter)
end

function Emitter:On(event, owner, fn)
    assert(owner ~= nil and type(fn) == "function", "Emitter:On(event, owner, fn)")
    local bucket = self.listeners[event]
    if not bucket then
        bucket = {}
        self.listeners[event] = bucket
    end
    bucket[owner] = fn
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
    for owner, fn in pairs(bucket) do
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

local global = Events.New()
Events.global = global

function PLib.On(event, owner, fn) global:On(event, owner, fn) end
function PLib.Off(event, owner) global:Off(event, owner) end
function PLib.Emit(event, ...) global:Emit(event, ...) end
