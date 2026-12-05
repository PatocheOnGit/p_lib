local Scheduler = { jobs = {}, order = {} }
PLib.Scheduler = Scheduler

local TIMER = "PLib.Scheduler"
local INTERVAL = 0.01
local DEFAULT_BUDGET = 2

local Job = {}
Job.__index = Job

function Job:Check()
    if SysTime() - self.started >= self.budget then coroutine.yield() end
end

function Job:Yield()
    coroutine.yield()
end

function Job:Cancelled()
    return self.cancelled == true
end

local function finish(id, job, ok, err)
    Scheduler.jobs[id] = nil
    for i, other in ipairs(Scheduler.order) do
        if other == id then
            table.remove(Scheduler.order, i)
            break
        end
    end
    if not ok then
        PLib.Log.Error("job %s failed: %s", tostring(id), tostring(err))
        if job.onError then PLib.Util.Protect("job error handler " .. tostring(id), job.onError, err) end
    elseif job.onDone and not job.cancelled then
        PLib.Util.Protect("job callback " .. tostring(id), job.onDone, err)
    end
    if #Scheduler.order == 0 then timer.Remove(TIMER) end
end

local function tick()
    local frameStart = SysTime()
    local ids = {}
    for i, id in ipairs(Scheduler.order) do ids[i] = id end
    for _, id in ipairs(ids) do
        local job = Scheduler.jobs[id]
        if job then
            job.started = SysTime()
            job.steps = job.steps + 1
            local ok, result = coroutine.resume(job.co, job)
            if not ok then
                finish(id, job, false, result)
            elseif coroutine.status(job.co) == "dead" then
                finish(id, job, true, result)
            end
        end
        if SysTime() - frameStart > 8 / 1000 then break end
    end
end

function Scheduler.Run(id, fn, opts)
    opts = opts or {}
    assert(id ~= nil and type(fn) == "function", "Scheduler.Run(id, fn, opts)")
    if Scheduler.jobs[id] then Scheduler.Cancel(id) end
    local job = setmetatable({
        id = id,
        co = coroutine.create(fn),
        budget = (opts.budget or DEFAULT_BUDGET) / 1000,
        onDone = opts.onDone,
        onError = opts.onError,
        steps = 0,
        started = SysTime(),
    }, Job)
    Scheduler.jobs[id] = job
    Scheduler.order[#Scheduler.order + 1] = id
    if not timer.Exists(TIMER) then timer.Create(TIMER, INTERVAL, 0, tick) end
    return job
end

function Scheduler.Cancel(id)
    local job = Scheduler.jobs[id]
    if not job then return false end
    job.cancelled = true
    finish(id, job, true)
    return true
end

function Scheduler.IsRunning(id)
    return Scheduler.jobs[id] ~= nil
end

local batches = {}

function Scheduler.Batch(id, delay, flush)
    local batch = batches[id]
    if not batch then
        batch = { items = {}, flush = flush }
        batches[id] = batch
    end
    return function(item)
        batch.items[#batch.items + 1] = item
        if timer.Exists("PLib.Batch." .. id) then return end
        timer.Create("PLib.Batch." .. id, delay, 1, function()
            local items = batch.items
            batch.items = {}
            if #items > 0 then PLib.Util.Protect("batch " .. tostring(id), batch.flush, items) end
        end)
    end
end
