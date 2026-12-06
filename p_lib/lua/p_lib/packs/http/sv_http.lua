local Http = PLib.Http
local Config, Async, Util = PLib.Config, PLib.Async, PLib.Util

local METHODS = { GET = true, POST = true, PUT = true, PATCH = true, DELETE = true, HEAD = true }
local MAX_BODY = 1048576
local MAX_HEADERS = 32

Http.stats = Http.stats or { sent = 0, failed = 0, refused = 0 }
local waiting = {}
local limiters = {}

local function limiter(owner)
    local perMinute = Config.Get("p_lib.httpPerMinute")
    local entry = limiters[owner]
    if not entry or entry.perMinute ~= perMinute then
        entry = { perMinute = perMinute, bucket = PLib.RateLimit.New(perMinute, perMinute / 60) }
        limiters[owner] = entry
    end
    return entry.bucket
end

local function cleanHeaders(headers)
    local out, count = {}, 0
    for key, value in pairs(headers or {}) do
        count = count + 1
        if count > MAX_HEADERS then return nil, "too many headers" end
        if type(key) ~= "string" or not string.find(key, "^[%w%-]+$") or #key > 64 then return nil, "invalid header name" end
        value = tostring(value)
        if string.find(value, "[\r\n%z]") or #value > 1024 then return nil, "invalid header value" end
        out[key] = value
    end
    return out
end

local function refuse(promise, reason)
    Http.stats.refused = Http.stats.refused + 1
    PLib.Log.Warn("http request refused: %s", reason)
    promise:Reject(reason)
    return promise
end

-- Drop-in replacements of HTTP, used when their binary module is installed: gmsv_reqwest, then gmsv_chttp.
local BACKENDS = {
    reqwest = function()
        if not reqwest and util.IsBinaryModuleInstalled and util.IsBinaryModuleInstalled("reqwest") then pcall(require, "reqwest") end
        return reqwest
    end,
    chttp = function()
        if not CHTTP and util.IsBinaryModuleInstalled and util.IsBinaryModuleInstalled("chttp") then pcall(require, "chttp") end
        return CHTTP
    end,
    gmod = function() return HTTP end,
}

local chosen
function Http.Backend()
    local wanted = Config.Get("p_lib.httpBackend")
    if chosen and chosen.wanted == wanted then return chosen.fn, chosen.name end
    local order = wanted == "auto" and { "reqwest", "chttp", "gmod" } or { wanted, "gmod" }
    for _, name in ipairs(order) do
        local fn = BACKENDS[name]()
        if type(fn) == "function" then
            chosen = { wanted = wanted, fn = fn, name = name }
            return fn, name
        end
    end
end

local function send(opts, promise, parsed)
    local maxBytes = Config.Get("p_lib.httpMaxBytes")
    local started = SysTime()
    local request = Http.Backend()
    local ok = request({
        url = opts.url,
        method = opts.method,
        headers = opts.headers,
        body = opts.body,
        type = opts.contentType,
        timeout = Config.Get("p_lib.httpTimeout"),
        success = function(code, body, headers)
            if not promise:IsPending() then return end
            body = body or ""
            if #body > maxBytes then
                Http.stats.failed = Http.stats.failed + 1
                return promise:Reject("response too large")
            end
            Http.stats.sent = Http.stats.sent + 1
            promise:Resolve({ code = code, body = body, headers = headers or {}, ms = (SysTime() - started) * 1000, host = parsed.host })
        end,
        failed = function(reason)
            if not promise:IsPending() then return end
            Http.stats.failed = Http.stats.failed + 1
            promise:Reject(tostring(reason))
        end,
    })
    if ok == false and promise:IsPending() then
        Http.stats.failed = Http.stats.failed + 1
        promise:Reject("request not started")
    end
end

function Http.Request(opts)
    local promise = Async.Promise()
    if type(opts) ~= "table" then return refuse(promise, "options required") end
    if not Config.Get("p_lib.httpEnabled") then return refuse(promise, "http disabled (p_lib.httpEnabled)") end
    local allowed, parsed = Http.Allowed(opts.url, Config.Get("p_lib.httpHosts"))
    if not allowed then return refuse(promise, parsed) end
    local method = string.upper(opts.method or "GET")
    if not METHODS[method] then return refuse(promise, "invalid method") end
    local headers, err = cleanHeaders(opts.headers)
    if not headers then return refuse(promise, err) end
    if opts.body ~= nil and (type(opts.body) ~= "string" or #opts.body > MAX_BODY) then return refuse(promise, "invalid body") end
    local owner = type(opts.owner) == "string" and opts.owner or "p_lib"
    if not limiter(owner):Take(owner) then return refuse(promise, "rate limited (" .. owner .. ")") end
    local request = {
        url = opts.url,
        method = method,
        headers = headers,
        body = opts.body,
        contentType = opts.contentType or (opts.body and "application/json" or nil),
    }
    if Http.ready then send(request, promise, parsed) else waiting[#waiting + 1] = { request, promise, parsed } end
    return promise
end

function Http.Get(url, opts)
    opts = opts or {}
    opts.url, opts.method = url, "GET"
    return Http.Request(opts)
end

function Http.PostJSON(url, data, opts)
    opts = opts or {}
    local body = util.TableToJSON(data)
    if not body then return Async.Reject("could not encode JSON") end
    opts.url, opts.method, opts.body, opts.contentType = url, "POST", body, "application/json"
    return Http.Request(opts)
end

function Http.JSON(response)
    if type(response) ~= "table" then return nil end
    return PLib.Serialize.DecodeJSON(response.body, { maxBytes = Config.Get("p_lib.httpMaxBytes") })
end

function Http.Discord(webhook, message, opts)
    if not string.find(tostring(webhook), "^https://discord%.com/api/webhooks/%d+/[%w_%-]+$") and not string.find(tostring(webhook), "^https://discordapp%.com/api/webhooks/%d+/[%w_%-]+$") then
        return Async.Reject("not a Discord webhook URL")
    end
    if type(message) == "string" then message = { content = message } end
    if type(message.content) == "string" then message.content = Util.Utf8Truncate(message.content, 2000) end
    message.allowed_mentions = message.allowed_mentions or { parse = {} }
    return Http.PostJSON(webhook, message, opts)
end

hook.Add("Think", "PLib.Http.Ready", function()
    hook.Remove("Think", "PLib.Http.Ready")
    Http.ready = true
    for _, entry in ipairs(waiting) do send(entry[1], entry[2], entry[3]) end
    waiting = {}
end)

PLib.Addons.Extend(function(A)
    A.Http = {
        Request = function(opts)
            opts = opts or {}
            opts.owner = A.id
            return Http.Request(opts)
        end,
        Get = function(url, opts) opts = opts or {} opts.owner = A.id return Http.Get(url, opts) end,
        PostJSON = function(url, data, opts) opts = opts or {} opts.owner = A.id return Http.PostJSON(url, data, opts) end,
        Discord = function(webhook, message, opts) opts = opts or {} opts.owner = A.id return Http.Discord(webhook, message, opts) end,
        JSON = Http.JSON,
    }
end)
