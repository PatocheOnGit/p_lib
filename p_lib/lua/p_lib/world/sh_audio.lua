local Audio = { loops = {} }
PLib.Audio = Audio

local Net, Util = PLib.Net, PLib.Util
local PATH_PATTERN = "^[%w_%-/%.]+%.[wmo][apg][vg3]$"
local CATEGORIES = { ui = true, effects = true, music = true }

PLib.Self.Config.Define("audioDomains", { category = "world", type = "list", of = { type = "string", maxLength = 96, pattern = "^[%w%-%.%*]+$" }, maxItems = 16, default = {}, replicated = true })

for category in pairs(CATEGORIES) do
    PLib.Prefs.Define("p_lib_volume_" .. category, { type = "number", default = 1, min = 0, max = 1, step = 0.05, category = "sound", widget = "percent", help = "p_lib: " .. category .. " volume (0 - 1)" })
end

Net.Register("p_lib.audio", {
    dir = "toClient",
    fields = { { "path", "str", { max = 128, raw = true } }, { "category", "str", 16 }, { "volume", "u8" }, { "pitch", "u8" } },
})

function Audio.IsValidPath(path)
    if type(path) ~= "string" or #path > 128 or string.find(path, "..", 1, true) or string.find(path, "^/") then return false end
    local extension = string.match(path, "%.(%w+)$")
    return string.find(path, PATH_PATTERN) ~= nil and (extension == "wav" or extension == "mp3" or extension == "ogg")
end

function Audio.IsAllowedURL(url)
    if type(url) ~= "string" or #url > 512 or string.find(url, "[%s%c\"'<>\\]") then return false end
    local authority = string.match(url, "^https://([^/?#]+)")
    if not authority or string.find(authority, "@", 1, true) then return false end
    local host = string.match(authority, "^([%w%-%.]+):?%d*$")
    if not host then return false end
    host = string.lower(host)
    for _, pattern in ipairs(PLib.Config.Get("p_lib.audioDomains")) do
        if PLib.Util.MatchAny(host, { pattern }) then return true end
    end
    return false
end

if SERVER then
    function Audio.PlayFor(recipients, path, opts)
        assert(Audio.IsValidPath(path), "Audio.PlayFor: invalid sound path " .. tostring(path))
        opts = opts or {}
        Net.Send("p_lib.audio", {
            path = path,
            category = CATEGORIES[opts.category] and opts.category or "effects",
            volume = math.floor(math.max(0, math.min(100, (opts.volume or 1) * 100))),
            pitch = math.floor(math.max(50, math.min(255, opts.pitch or 100))),
        }, recipients)
    end
else
    local function volumeFor(category)
        return PLib.Prefs.Get("p_lib_volume_" .. (CATEGORIES[category] and category or "effects")) or 1
    end

    Audio.VolumeFor = volumeFor

    function Audio.Play(path, opts)
        if not Audio.IsValidPath(path) then return false end
        opts = opts or {}
        local volume = (opts.volume or 1) * volumeFor(opts.category)
        if volume <= 0 then return true end
        sound.PlayFile("sound/" .. path, "noplay", function(channel)
            if not IsValid(channel) then return end
            channel:SetVolume(volume)
            if opts.pitch then channel:SetPlaybackRate(opts.pitch / 100) end
            channel:Play()
        end)
        return true
    end

    function Audio.Play3D(path, pos, opts)
        if not Audio.IsValidPath(path) then return false end
        opts = opts or {}
        sound.Play(path, pos, opts.level or 75, opts.pitch or 100, (opts.volume or 1) * volumeFor(opts.category or "effects"))
        return true
    end

    function Audio.Loop(id, path, ent, opts)
        if not Audio.IsValidPath(path) or not IsValid(ent) then return false end
        Audio.StopLoop(id)
        opts = opts or {}
        local patch = CreateSound(ent, path)
        patch:PlayEx((opts.volume or 1) * volumeFor(opts.category or "effects"), opts.pitch or 100)
        Audio.loops[id] = patch
        return true
    end

    function Audio.StopLoop(id, fade)
        local patch = Audio.loops[id]
        if not patch then return end
        if fade then patch:FadeOut(fade) else patch:Stop() end
        Audio.loops[id] = nil
    end

    function Audio.Stream(url, opts, callback)
        if not Audio.IsAllowedURL(url) then
            if callback then callback(nil, "not allowed") end
            return false
        end
        opts = opts or {}
        sound.PlayURL(url, "noblock", function(channel, code, err)
            if IsValid(channel) then
                channel:SetVolume((opts.volume or 1) * volumeFor(opts.category or "music"))
                channel:Play()
            end
            if callback then callback(channel, err or code) end
        end)
        return true
    end

    Net.Receive("p_lib.audio", function(data)
        if Util.RunHook("PLib.Audio.Play", data.path, data.category) == false then return end
        Audio.Play(data.path, { category = data.category, volume = data.volume / 100, pitch = data.pitch })
    end)
end
