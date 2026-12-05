local Http = PLib.Http or {}
PLib.Http = Http

local S = PLib.Self
local HOST = { type = "string", maxLength = 96, pattern = "^[%w%-%.%*]+$" }

S.Config.Define("httpEnabled", { category = "http", type = "bool", default = false })
S.Config.Define("httpHosts", { category = "http", type = "list", of = HOST, maxItems = 32, default = {} })
S.Config.Define("httpTimeout", { category = "http", type = "int", default = 10, min = 1, max = 60 })
S.Config.Define("httpMaxBytes", { category = "http", type = "int", default = 1048576, min = 1024, max = 8388608 })
S.Config.Define("httpPerMinute", { category = "http", type = "int", default = 30, min = 1, max = 600 })
S.Config.Define("imageHosts", { category = "http", type = "list", of = HOST, maxItems = 32, default = {}, replicated = true })
S.Config.Define("imageMaxBytes", { category = "http", type = "int", default = 2097152, min = 16384, max = 8388608, replicated = true })

function Http.ParseURL(url)
    if type(url) ~= "string" or #url > 2048 or string.find(url, "[%s%c\"'<>\\]") then return nil, "invalid url" end
    local scheme, rest = string.match(url, "^(%a[%w+.-]*)://(.+)$")
    if not scheme then return nil, "invalid url" end
    scheme = string.lower(scheme)
    if scheme ~= "https" then return nil, "https only" end
    local authority, path = string.match(rest, "^([^/?#]+)(.*)$")
    if not authority or string.find(authority, "@", 1, true) then return nil, "invalid host" end
    local host, port = string.match(authority, "^([^:]+):?(%d*)$")
    if not host or #host > 253 then return nil, "invalid host" end
    host = string.lower(host)
    if string.find(host, "^%.") or string.find(host, "%.$") or string.find(host, "%.%.") or not string.find(host, "^[%w%-%.]+$") then return nil, "invalid host" end
    return { scheme = scheme, host = host, port = port ~= "" and tonumber(port) or nil, path = path ~= "" and path or "/" }
end

function Http.HostMatches(host, pattern)
    pattern = string.lower(pattern)
    if pattern == host then return true end
    local suffix = string.match(pattern, "^%*%.(.+)$")
    return suffix ~= nil and #host > #suffix + 1 and string.sub(host, -(#suffix + 1)) == "." .. suffix
end

function Http.Allowed(url, list)
    local parsed, err = Http.ParseURL(url)
    if not parsed then return false, err end
    for _, pattern in ipairs(list) do
        if Http.HostMatches(parsed.host, pattern) then return true, parsed end
    end
    return false, "host not allowed: " .. parsed.host
end

function Http.ImageKind(data)
    if type(data) ~= "string" then return nil end
    if string.sub(data, 1, 8) == "\137PNG\r\n\26\n" then return "png" end
    if string.sub(data, 1, 3) == "\255\216\255" then return "jpg" end
end
