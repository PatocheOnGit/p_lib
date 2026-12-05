local Async = {}
PLib.Async = Async

local PENDING, FULFILLED, REJECTED = 0, 1, 2

local Promise = {}
Promise.__index = Promise

local function isPromise(v)
    return type(v) == "table" and getmetatable(v) == Promise
end

Async.IsPromise = isPromise

local function settle(p, state, value)
    if p.state ~= PENDING then return end
    p.state, p.value = state, value
    local handlers = p.handlers
    p.handlers = nil
    for i = 1, #handlers do handlers[i]() end
    if state == REJECTED and #handlers == 0 then
        p.unhandled = true
        timer.Simple(0, function()
            if p.unhandled then PLib.Log.Debug("unhandled promise rejection: %s", tostring(value)) end
        end)
    end
end

local function resolve(p, value)
    if isPromise(value) then
        if value == p then return settle(p, REJECTED, "promise resolved with itself") end
        value:Then(function(v) resolve(p, v) end, function(e) settle(p, REJECTED, e) end)
        return
    end
    settle(p, FULFILLED, value)
end

function Async.Promise(executor)
    local p = setmetatable({ state = PENDING, handlers = {} }, Promise)
    if executor then
        local ok, err = pcall(executor, function(v) resolve(p, v) end, function(e) settle(p, REJECTED, e) end)
        if not ok then settle(p, REJECTED, err) end
    end
    return p
end

function Promise:Resolve(value) resolve(self, value) end
function Promise:Reject(err) settle(self, REJECTED, err) end
function Promise:IsPending() return self.state == PENDING end
function Promise:IsFulfilled() return self.state == FULFILLED end
function Promise:IsRejected() return self.state == REJECTED end
function Promise:Value() return self.value end

function Promise:Then(onFulfilled, onRejected)
    local nextPromise = Async.Promise()
    local function run()
        self.unhandled = nil
        local handler = self.state == FULFILLED and onFulfilled or onRejected
        if not handler then
            if self.state == FULFILLED then resolve(nextPromise, self.value) else settle(nextPromise, REJECTED, self.value) end
            return
        end
        local ok, result = pcall(handler, self.value)
        if ok then resolve(nextPromise, result) else settle(nextPromise, REJECTED, result) end
    end
    if self.state == PENDING then
        self.handlers[#self.handlers + 1] = run
    else
        run()
    end
    return nextPromise
end

function Promise:Catch(onRejected)
    return self:Then(nil, onRejected)
end

function Promise:Finally(fn)
    return self:Then(function(v)
        fn()
        return v
    end, function(e)
        fn()
        error(e, 0)
    end)
end

function Async.Resolve(value)
    local p = Async.Promise()
    resolve(p, value)
    return p
end

function Async.Reject(err)
    local p = Async.Promise()
    settle(p, REJECTED, err)
    return p
end

function Async.All(list)
    local p = Async.Promise()
    local results, remaining = {}, #list
    if remaining == 0 then
        resolve(p, results)
        return p
    end
    for i, item in ipairs(list) do
        local item_p = isPromise(item) and item or Async.Resolve(item)
        item_p:Then(function(v)
            results[i] = v
            remaining = remaining - 1
            if remaining == 0 then resolve(p, results) end
        end, function(e) settle(p, REJECTED, e) end)
    end
    return p
end

function Async.Race(list)
    local p = Async.Promise()
    for _, item in ipairs(list) do
        local item_p = isPromise(item) and item or Async.Resolve(item)
        item_p:Then(function(v) resolve(p, v) end, function(e) settle(p, REJECTED, e) end)
    end
    return p
end

function Async.Delay(seconds, value)
    local p = Async.Promise()
    timer.Simple(seconds, function() resolve(p, value) end)
    return p
end

function Async.Timeout(promise, seconds, reason)
    return Async.Race({ promise, Async.Delay(seconds):Then(function() error(reason or "timeout", 0) end) })
end

function Async.Wrap(fn, ...)
    local args = { ... }
    local n = select("#", ...)
    return Async.Promise(function(ok, fail)
        args[n + 1] = function(result, err)
            if result == nil and err ~= nil then fail(err) else ok(result) end
        end
        fn(unpack(args, 1, n + 1))
    end)
end

local runners = setmetatable({}, { __mode = "k" })

function Async.Run(fn, ...)
    local p = Async.Promise()
    local co = coroutine.create(fn)
    local function step(...)
        local ok, result = coroutine.resume(co, ...)
        if not ok then
            runners[co] = nil
            settle(p, REJECTED, result)
            return
        end
        if coroutine.status(co) == "dead" then
            runners[co] = nil
            resolve(p, result)
        end
    end
    runners[co] = step
    step(...)
    return p
end

function Async.Await(promise)
    if not isPromise(promise) then return promise end
    if promise.state == FULFILLED then return promise.value end
    if promise.state == REJECTED then
        promise.unhandled = nil
        error(promise.value, 0)
    end
    local runner = runners[coroutine.running() or false]
    assert(runner, "Async.Await must run inside Async.Run")
    promise:Then(function(v) runner(true, v) end, function(e) runner(false, e) end)
    local ok, value = coroutine.yield()
    if not ok then error(value, 0) end
    return value
end

local debounceId = 0

function Async.Debounce(fn, delay)
    debounceId = debounceId + 1
    local id = "PLib.Debounce." .. debounceId
    local args, n = {}, 0
    return function(...)
        args, n = { ... }, select("#", ...)
        timer.Create(id, delay, 1, function() fn(unpack(args, 1, n)) end)
    end
end

function Async.Throttle(fn, interval)
    local last = -math.huge
    return function(...)
        local now = SysTime()
        if now - last < interval then return false end
        last = now
        fn(...)
        return true
    end
end

function Async.Retry(fn, attempts, baseDelay)
    attempts = attempts or 3
    baseDelay = baseDelay or 1
    local p = Async.Promise()
    local function try(attempt)
        local ok, result = pcall(fn, attempt)
        local promise = ok and (isPromise(result) and result or Async.Resolve(result)) or Async.Reject(result)
        promise:Then(function(v) resolve(p, v) end, function(e)
            if attempt >= attempts then return settle(p, REJECTED, e) end
            timer.Simple(baseDelay * 2 ^ (attempt - 1), function() try(attempt + 1) end)
        end)
    end
    try(1)
    return p
end
