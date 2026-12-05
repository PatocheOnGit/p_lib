local Net, Config, Perm, Util = PLib.Net, PLib.Config, PLib.Perm, PLib.Util

local Sync = { ready = setmetatable({}, { __mode = "k" }), waiting = setmetatable({}, { __mode = "k" }), editors = setmetatable({}, { __mode = "k" }) }
PLib.Sync = Sync

PLib.NOTIFY_INFO, PLib.NOTIFY_SUCCESS, PLib.NOTIFY_ERROR, PLib.NOTIFY_WARNING = 0, 1, 2, 3

local NS = { max = 32, pattern = "^[%a][%w_]*$" }

Net.Register("p_lib.hello", { dir = "toServer", rate = { 2, 0.2 } })
Net.Register("p_lib.perms", { dir = "toClient", fields = { { "list", "list", { of = "str", max = 1024, item = 96 } } } })
Net.Register("p_lib.config", { dir = "toClient", fields = { { "values", "json" }, { "all", "bool" } } })
Net.Register("p_lib.notify", { dir = "toClient", fields = { { "ns", "str", NS }, { "key", "str", 96 }, { "args", "json" }, { "kind", "u8" } } })
Net.Register("p_lib.config.open", { dir = "toServer", rate = { 3, 0.5 } })
Net.Register("p_lib.config.set", {
    dir = "toServer",
    rate = { 10, 2 },
    fields = { { "key", "str", 96 }, { "value", "str", { max = 8192, raw = true } } },
})
Net.Register("p_lib.config.reset", { dir = "toServer", rate = { 10, 2 }, fields = { { "key", "str", 96 } } })

if SERVER then
    function Sync.IsReady(ply)
        return Sync.ready[ply] == true
    end

    function Sync.WhenReady(ply, fn)
        if Sync.ready[ply] then return fn(ply) end
        Sync.waiting[ply] = Sync.waiting[ply] or {}
        table.insert(Sync.waiting[ply], fn)
    end

    function Sync.ReadyPlayers()
        local list = {}
        for _, ply in player.Iterator() do
            if Sync.ready[ply] then list[#list + 1] = ply end
        end
        return list
    end

    function Sync.SendPerms(ply)
        Perm.Invalidate(ply)
        Net.Send("p_lib.perms", { list = Perm.GrantedFor(ply) }, ply)
    end

    function Sync.EditableNamespaces(ply)
        local set = {}
        for _, ns in ipairs(Config.Namespaces()) do
            if Perm.Has(ply, ns .. ".config") then set[ns] = true end
        end
        return set
    end

    function Sync.SendConfig(ply, all)
        if all then
            local editable = Sync.EditableNamespaces(ply)
            Net.Send("p_lib.config", { values = Config.Snapshot(function(def) return editable[def.namespace] or def.replicated == true end), all = true }, ply)
        else
            Net.Send("p_lib.config", { values = Config.Snapshot(Config.Replicated), all = false }, ply)
        end
    end

    function Sync.BroadcastConfig(key)
        local def = Config.defs[key]
        if not def then return end
        if def.replicated then
            local ready = Sync.ReadyPlayers()
            if #ready > 0 then Net.Send("p_lib.config", { values = Config.Snapshot(Config.Replicated), all = false }, ready) end
        end
        for ply in pairs(Sync.editors) do
            if IsValid(ply) and Perm.Has(ply, def.namespace .. ".config") then Sync.SendConfig(ply, true) end
        end
    end

    Net.Receive("p_lib.hello", function(ply)
        if Sync.ready[ply] then return end
        Sync.ready[ply] = true
        Sync.SendConfig(ply, false)
        Sync.SendPerms(ply)
        Util.RunHook("PLib.PlayerReady", ply)
        local queue = Sync.waiting[ply]
        Sync.waiting[ply] = nil
        for _, fn in ipairs(queue or {}) do Util.Protect("PLib.Sync.WhenReady", fn, ply) end
    end)

    hook.Add("PlayerDisconnected", "PLib.Sync", function(ply)
        Sync.ready[ply] = nil
        Sync.waiting[ply] = nil
        Sync.editors[ply] = nil
    end)

    local function resyncPerms(ply)
        if not IsValid(ply) then return end
        timer.Create("PLib.PermSync." .. ply:UserID(), 0.5, 1, function()
            if not IsValid(ply) or not Sync.ready[ply] then return end
            Sync.SendPerms(ply)
            if Sync.editors[ply] then Sync.SendConfig(ply, true) end
            Util.RunHook("PLib.Perm.OnChanged", ply)
        end)
    end

    Sync.ResyncPerms = resyncPerms

    hook.Add("CAMI.PlayerUsergroupChanged", "PLib.Perm", resyncPerms)
    hook.Add("CAMI.SteamIDUsergroupChanged", "PLib.Perm", function(steamId)
        local ply = player.GetBySteamID(steamId)
        if ply then resyncPerms(ply) end
    end)

    function PLib.Notify(recipients, ns, key, args, kind)
        if recipients == PLib.Console then
            PLib.Log.Info("%s", PLib.I18n.T(ns, key, args))
            return
        end
        if recipients == nil then return end
        Net.Send("p_lib.notify", { ns = ns, key = key, args = args or {}, kind = kind or PLib.NOTIFY_INFO }, recipients)
    end
else
    local KINDS = {
        [PLib.NOTIFY_INFO] = { NOTIFY_GENERIC, "buttons/lightswitch2.wav" },
        [PLib.NOTIFY_SUCCESS] = { NOTIFY_GENERIC, "buttons/button14.wav" },
        [PLib.NOTIFY_ERROR] = { NOTIFY_ERROR, "buttons/button10.wav" },
        [PLib.NOTIFY_WARNING] = { NOTIFY_HINT, "buttons/button16.wav" },
    }

    function PLib.Notify(ns, key, args, kind)
        local text = PLib.I18n.T(ns, key, args)
        if Util.RunHook("PLib.Notify.Show", kind, text, ns, key, args) == true then return end
        local spec = KINDS[kind or PLib.NOTIFY_INFO] or KINDS[PLib.NOTIFY_INFO]
        notification.AddLegacy(text, spec[1], 4)
        surface.PlaySound(spec[2])
        MsgC(Color(124, 158, 255), "[" .. ns .. "] ", color_white, text, "\n")
    end

    Net.Receive("p_lib.notify", function(data)
        PLib.Notify(data.ns, data.key, data.args, data.kind)
    end)

    Config.fullLoaded = false

    Net.Receive("p_lib.config", function(data)
        if data.all then
            Config.Apply(data.values, function() return true end)
            Config.fullLoaded = true
            Util.RunHook("PLib.Config.OnFullSnapshot")
        else
            Config.Apply(data.values, Config.Replicated)
        end
    end)

    Net.Receive("p_lib.perms", function(data)
        Perm.SetGranted(data.list)
    end)

    function Sync.Hello()
        if Sync.sent then return end
        Sync.sent = true
        Net.SendToServer("p_lib.hello")
    end

    hook.Add("InitPostEntity", "PLib.Hello", Sync.Hello)
    if IsValid(LocalPlayer()) then timer.Simple(0, Sync.Hello) end
end
