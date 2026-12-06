local Http = PLib.Http
local Config, Async, Serialize = PLib.Config, PLib.Async, PLib.Serialize

local Images = PLib.Images or { cache = {}, pending = {} }
PLib.Images = Images

local FOLDER = "p_lib/images/"
local MAX_ACTIVE = 2
local queue, active = {}, 0

file.CreateDir("p_lib")
file.CreateDir("p_lib/images")

local function fileFor(url, kind)
    return FOLDER .. string.format("%08x_%d.%s", Serialize.CRC32(url), #url, kind)
end

local function existing(url)
    for _, kind in ipairs({ "png", "jpg" }) do
        local path = fileFor(url, kind)
        if file.Exists(path, "DATA") then return path end
    end
end

local function finish(url, path, err)
    local entry = { path = path, error = err }
    if path then
        entry.material = Material("data/" .. path, "smooth mips")
        entry.asset = "asset://garrysmod/data/" .. path
    end
    Images.cache[url] = entry
    local waiting = Images.pending[url]
    Images.pending[url] = nil
    for _, promise in ipairs(waiting or {}) do
        if path then promise:Resolve(entry) else promise:Reject(err) end
    end
end

local function pump()
    while active < MAX_ACTIVE and #queue > 0 do
        local url = table.remove(queue, 1)
        active = active + 1
        local maxBytes = Config.Get("p_lib.imageMaxBytes")
        http.Fetch(url, function(body, _, _, code)
            active = active - 1
            local kind = Http.ImageKind(body)
            if code ~= 200 then finish(url, nil, "http " .. tostring(code))
            elseif #body > maxBytes then finish(url, nil, "too large")
            elseif not kind then finish(url, nil, "not a PNG or JPEG image")
            else
                local path = fileFor(url, kind)
                file.Write(path, body)
                finish(url, path)
            end
            pump()
        end, function(reason)
            active = active - 1
            finish(url, nil, tostring(reason))
            pump()
        end)
    end
end

-- opts.hosts: extra allowed hosts (an addon's own list, see A.Images).
function Images.Get(url, opts)
    local cached = Images.cache[url]
    if cached then
        if cached.path then return Async.Resolve(cached) end
        return Async.Reject(cached.error)
    end
    local allowed, err = Http.Allowed(url, Config.Get("p_lib.imageHosts"))
    if not allowed and opts and type(opts.hosts) == "table" and #opts.hosts > 0 then allowed, err = Http.Allowed(url, opts.hosts) end
    if not allowed then return Async.Reject(err) end
    local path = existing(url)
    if path then
        finish(url, path)
        return Async.Resolve(Images.cache[url])
    end
    local promise = Async.Promise()
    if Images.pending[url] then
        table.insert(Images.pending[url], promise)
        return promise
    end
    Images.pending[url] = { promise }
    queue[#queue + 1] = url
    pump()
    return promise
end

function Images.Clear()
    for _, name in ipairs((file.Find(FOLDER .. "*", "DATA"))) do file.Delete(FOLDER .. name) end
    Images.cache = {}
end
