local Net = { messages = {}, codecs = {}, abuse = setmetatable({}, { __mode = "k" }) }
PLib.Net = Net

local Util = PLib.Util

local NAME_PATTERN = "^[%a][%w_]*%.[%w_%.]+$"
local DEFAULT_RATE = { 5, 1 }
local MAX_LIST = 1024
local MAX_DATA = 60000
local HUGE = math.huge

local codecs = Net.codecs

local function accept(_, v) return true, v end

local function finite(n)
    return type(n) == "number" and n == n and n ~= HUGE and n ~= -HUGE
end

local function unsigned(bits)
    local limit = 2 ^ bits
    return {
        bits = function() return bits end,
        write = function(v)
            assert(type(v) == "number" and v >= 0 and v < limit and v % 1 == 0, "Net: unsigned value out of range")
            net.WriteUInt(v, bits)
        end,
        read = function() return net.ReadUInt(bits) end,
        check = function(f, v)
            if f.min and v < f.min then return false end
            if f.max and v > f.max then return false end
            return true, v
        end,
    }
end

local function signed(bits)
    local limit = 2 ^ (bits - 1)
    return {
        bits = function() return bits end,
        write = function(v)
            assert(type(v) == "number" and v >= -limit and v < limit and v % 1 == 0, "Net: signed value out of range")
            net.WriteInt(v, bits)
        end,
        read = function() return net.ReadInt(bits) end,
        check = function(f, v)
            if f.min and v < f.min then return false end
            if f.max and v > f.max then return false end
            return true, v
        end,
    }
end

codecs.u8, codecs.u16, codecs.u32 = unsigned(8), unsigned(16), unsigned(32)
codecs.i8, codecs.i16, codecs.i32 = signed(8), signed(16), signed(32)

codecs.bool = {
    bits = function() return 1 end,
    write = function(v) net.WriteBool(v == true) end,
    read = function() return net.ReadBool() end,
    check = accept,
}

codecs.float = {
    bits = function() return 32 end,
    write = function(v) net.WriteFloat(v or 0) end,
    read = function() return net.ReadFloat() end,
    check = function(f, v)
        if not finite(v) then return false end
        if f.min and v < f.min then return false end
        if f.max and v > f.max then return false end
        return true, v
    end,
}

codecs.double = {
    bits = function() return 64 end,
    write = function(v) net.WriteDouble(v or 0) end,
    read = function() return net.ReadDouble() end,
    check = codecs.float.check,
}

codecs.vec = {
    bits = function() return 96 end,
    write = function(v) net.WriteVector(v) end,
    read = function() return net.ReadVector() end,
    check = function(_, v)
        if not finite(v.x) or not finite(v.y) or not finite(v.z) then return false end
        return true, v
    end,
}

codecs.ang = {
    bits = function() return 96 end,
    write = function(v) net.WriteAngle(v) end,
    read = function() return net.ReadAngle() end,
    check = function(_, v)
        if not finite(v.p) or not finite(v.y) or not finite(v.r) then return false end
        return true, v
    end,
}

codecs.ent = {
    bits = function() return 16 end,
    write = function(v) net.WriteEntity(v or NULL) end,
    read = function() return net.ReadEntity() end,
    check = accept,
}

-- A player as its entity index, on just enough bits for the server's slot count (8 on a 128-slot server).
-- Anything that is not a valid player is refused, unless the field is optional: then it reads as NULL.
local cachedPlayerBits
local function playerBits()
    if cachedPlayerBits then return cachedPlayerBits end
    local slots = game.MaxPlayers and game.MaxPlayers() or 128
    local bits, largest = 1, 1
    while largest < slots do
        bits = bits + 1
        largest = largest * 2 + 1
    end
    cachedPlayerBits = bits
    return bits
end

codecs.player = {
    bits = function() return playerBits() end,
    write = function(v)
        local index = (IsValid(v) and v:IsPlayer()) and v:EntIndex() or 0
        net.WriteUInt(index, playerBits())
    end,
    read = function()
        local index = net.ReadUInt(playerBits())
        if index == 0 then return NULL end
        return Entity(index)
    end,
    check = function(f, v)
        if IsValid(v) and v:IsPlayer() then return true, v end
        if f.optional then return true, NULL end
        return false
    end,
}

codecs.color = {
    bits = function() return 32 end,
    write = function(v)
        net.WriteUInt(v.r, 8)
        net.WriteUInt(v.g, 8)
        net.WriteUInt(v.b, 8)
        net.WriteUInt(v.a or 255, 8)
    end,
    read = function() return Color(net.ReadUInt(8), net.ReadUInt(8), net.ReadUInt(8), net.ReadUInt(8)) end,
    check = accept,
}

codecs.str = {
    bits = function(f) return (f.max * 4 + 1) * 8 end,
    write = function(v) net.WriteString(v or "") end,
    read = function() return net.ReadString() end,
    check = function(f, v)
        if f.raw then
            local length = Util.Utf8Length(v)
            if not length or length > f.max then return false end
            return true, v
        end
        local clean = Util.Sanitize(v)
        if not clean then return false end
        local length = Util.Utf8Length(clean)
        if length > f.max or length < (f.min or 0) then return false end
        if f.pattern and not string.find(clean, f.pattern) then return false end
        return true, clean
    end,
}

codecs.steamid = {
    bits = function() return 18 * 8 end,
    write = function(v) net.WriteString(v or "") end,
    read = function() return net.ReadString() end,
    check = function(_, v)
        if not Util.IsSteamID64(v) then return false end
        return true, v
    end,
}

codecs.data = {
    bits = function(f) return 16 + f.max * 8 end,
    write = function(v, f)
        assert(type(v) == "string" and #v <= f.max, "Net: data too long")
        net.WriteUInt(#v, 16)
        if #v > 0 then net.WriteData(v, #v) end
    end,
    read = function(f)
        local len = net.ReadUInt(16)
        if len > f.max then return nil end
        if len == 0 then return "" end
        return net.ReadData(len)
    end,
    check = function(_, v)
        if type(v) ~= "string" then return false end
        return true, v
    end,
}

local JSON_COMPRESS = 8192
local JSON_MAX = 60000
local JSON_UNPACKED_MAX = 16 * 1024 * 1024

codecs.json = {
    bits = function() return 65000 * 8 end,
    write = function(v)
        local text = util.TableToJSON(v or {}) or "{}"
        local packed = #text > JSON_COMPRESS and util.Compress(text)
        if packed and #packed < #text then
            assert(#packed <= JSON_MAX, "Net: json field too large even compressed (" .. #packed .. " bytes)")
            net.WriteBool(true)
            net.WriteUInt(#packed, 16)
            net.WriteData(packed, #packed)
            return
        end
        assert(#text <= JSON_MAX, "Net: json field too large (" .. #text .. " bytes)")
        net.WriteBool(false)
        net.WriteString(text)
    end,
    read = function()
        if not net.ReadBool() then return util.JSONToTable(net.ReadString()) end
        local size = net.ReadUInt(16)
        if size == 0 then return nil end
        local text = util.Decompress(net.ReadData(size), JSON_UNPACKED_MAX)
        return text and util.JSONToTable(text)
    end,
    check = function(_, v)
        if type(v) ~= "table" then return false end
        return true, v
    end,
}

codecs.list = {
    bits = function(f) return 16 + f.max * f.item.codec.bits(f.item) end,
    write = function(v, f)
        assert(type(v) == "table" and #v <= f.max, "Net: list too long")
        net.WriteUInt(#v, 16)
        local item = f.item
        for i = 1, #v do item.codec.write(v[i], item) end
    end,
    read = function(f)
        local count = net.ReadUInt(16)
        if count > f.max then return nil end
        local item, out = f.item, {}
        for i = 1, count do
            local ok, value = item.codec.check(item, item.codec.read(item))
            if not ok then return nil end
            out[i] = value
        end
        return out
    end,
    check = function(_, v)
        if v == nil then return false end
        return true, v
    end,
}

function Net.RegisterCodec(name, codec)
    assert(codec.bits and codec.write and codec.read and codec.check, "Net.RegisterCodec: bits, write, read and check are required")
    codecs[name] = codec
end

local function normalizeField(spec, toServer, path)
    local name, kind, opts = spec[1], spec[2], spec[3]
    assert(type(name) == "string" and codecs[kind], "Net: invalid field " .. tostring(name) .. " in " .. path)
    local field = { name = name, kind = kind, codec = codecs[kind] }
    if type(opts) == "number" then
        field.max = opts
    elseif type(opts) == "table" then
        for k, v in pairs(opts) do field[k] = v end
    end
    if kind == "str" then assert(field.max and field.max > 0, "Net: string field " .. name .. " needs a max length") end
    if kind == "data" then
        assert(field.max and field.max > 0 and field.max <= MAX_DATA, "Net: data field " .. name .. " needs a max length <= " .. MAX_DATA)
    end
    if kind == "list" then
        assert(field.of and codecs[field.of] and field.of ~= "list" and field.of ~= "json", "Net: invalid list item type for " .. name)
        field.max = math.min(field.max or 64, MAX_LIST)
        field.item = normalizeField({ name .. "[]", field.of, field.item }, toServer, path)
    end
    if kind == "json" then assert(not toServer, "Net: json fields are not allowed from clients (" .. path .. ")") end
    return field
end

function Net.Register(name, def)
    assert(type(name) == "string" and string.find(name, NAME_PATTERN), "Net.Register: invalid name " .. tostring(name))
    assert(def.dir == "toServer" or def.dir == "toClient", "Net.Register: dir must be toServer or toClient")
    local toServer = def.dir == "toServer"
    local fields, maxBits = {}, 0
    for i, spec in ipairs(def.fields or {}) do
        local field = normalizeField(spec, toServer, name)
        fields[i] = field
        maxBits = maxBits + field.codec.bits(field)
    end
    local rate = def.rate or (toServer and DEFAULT_RATE)
    local previous = Net.messages[name]
    local msg = {
        name = name,
        dir = def.dir,
        fields = fields,
        maxBits = maxBits,
        privilege = def.privilege,
        limiter = rate and PLib.RateLimit.New(rate[1], rate[2]),
        handler = previous and previous.handler,
    }
    Net.messages[name] = msg
    if SERVER then util.AddNetworkString(name) end
    if (toServer and SERVER) or (not toServer and CLIENT) then
        net.Receive(name, function(len, ply) Net.Dispatch(msg, len, ply) end)
    end
    return msg
end

function Net.Receive(name, fn)
    local msg = Net.messages[name]
    assert(msg, "Net.Receive: unknown message " .. tostring(name))
    msg.handler = fn
end

local function reject(ply, msg, reason)
    msg.rejected = (msg.rejected or 0) + 1
    if SERVER and IsValid(ply) then Net.abuse[ply] = (Net.abuse[ply] or 0) + 1 end
    PLib.Log.Debug("rejected %s from %s (%s)", msg.name, tostring(ply), reason)
    Util.RunHook("PLib.Net.OnRejected", ply, msg.name, reason)
end

function Net.Decode(msg)
    local data = {}
    for _, field in ipairs(msg.fields) do
        local value = field.codec.read(field)
        if value == nil then return nil, field.name end
        local ok, clean = field.codec.check(field, value)
        if not ok then return nil, field.name end
        data[field.name] = clean
    end
    return data
end

function Net.Dispatch(msg, len, ply)
    msg.receivedCount = (msg.receivedCount or 0) + 1
    msg.receivedBits = (msg.receivedBits or 0) + len
    if SERVER then
        if not IsValid(ply) then return end
        if msg.limiter and not msg.limiter:Take(ply) then return reject(ply, msg, "rate") end
        if len > msg.maxBits then return reject(ply, msg, "size") end
    end
    local data, badField = Net.Decode(msg)
    if not data then return reject(ply, msg, "field " .. tostring(badField)) end
    if SERVER and msg.privilege and not PLib.Perm.Has(ply, msg.privilege) then
        return reject(ply, msg, "denied")
    end
    if not msg.handler then return end
    local ok, err
    if SERVER then
        ok, err = xpcall(msg.handler, debug.traceback, ply, data)
    else
        ok, err = xpcall(msg.handler, debug.traceback, data)
    end
    if not ok then PLib.Log.Error("handler for %s failed: %s", msg.name, err) end
end

local EMPTY = {}

local function start(name, dir, data)
    local msg = Net.messages[name]
    assert(msg, "Net: unknown message " .. tostring(name))
    assert(msg.dir == dir, "Net: wrong direction for " .. name)
    net.Start(name)
    data = data or EMPTY
    for _, field in ipairs(msg.fields) do
        field.codec.write(data[field.name], field)
    end
    msg.sentCount = (msg.sentCount or 0) + 1
    if net.BytesWritten then msg.sentBytes = (msg.sentBytes or 0) + (net.BytesWritten() or 0) end
end

function Net.Send(name, data, recipients)
    assert(SERVER, "Net.Send is server-side")
    start(name, "toClient", data)
    if recipients == nil then
        net.Broadcast()
    else
        net.Send(recipients)
    end
end

function Net.SendToServer(name, data)
    assert(CLIENT, "Net.SendToServer is client-side")
    start(name, "toServer", data)
    net.SendToServer()
end

function Net.AbuseCount(ply)
    return Net.abuse[ply] or 0
end
