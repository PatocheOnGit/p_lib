local Chat = {}
PLib.Chat = Chat

local Net, Util, I18n = PLib.Net, PLib.Util, PLib.I18n

Chat.palette = {
    primary = Color(124, 158, 255),
    success = Color(80, 200, 120),
    warning = Color(240, 180, 60),
    danger = Color(240, 90, 90),
    muted = Color(160, 170, 185),
    text = Color(235, 240, 245),
}

Net.Register("p_lib.chat", { dir = "toClient", fields = { { "ns", "str", { max = 32, pattern = "^[%a][%w_]*$" } }, { "key", "str", 96 }, { "args", "json" } } })

local function colorOf(token)
    local named = Chat.palette[token]
    if named then return named end
    return PLib.Color.Hex(token)
end

function Chat.Parse(template, args)
    local segments = {}
    local current = nil
    local i, n = 1, #template
    local function push(text)
        if text == "" then return end
        segments[#segments + 1] = { color = current, text = Util.Format(text, args) }
    end
    while i <= n do
        local open, close, token = string.find(template, "%[c=([#%w]+)%]", i)
        local reset, resetEnd = string.find(template, "[/c]", i, true)
        if not open and not reset then
            push(string.sub(template, i))
            break
        end
        if open and (not reset or open < reset) then
            push(string.sub(template, i, open - 1))
            current = colorOf(token)
            i = close + 1
        else
            push(string.sub(template, i, reset - 1))
            current = nil
            i = resetEnd + 1
        end
    end
    return segments
end

if SERVER then
    function Chat.Send(recipients, ns, key, args)
        Net.Send("p_lib.chat", { ns = ns, key = key, args = args or {} }, recipients)
    end

    function Chat.Broadcast(ns, key, args)
        Chat.Send(PLib.Sync.ReadyPlayers(), ns, key, args)
    end
else
    function Chat.Show(ns, key, args)
        local template = I18n.Raw(ns, key, args)
        local parts = { Chat.palette.primary, "[" .. (PLib.Get(ns) and PLib.Get(ns).name or ns) .. "] " }
        for _, segment in ipairs(Chat.Parse(template, args)) do
            parts[#parts + 1] = segment.color or Chat.palette.text
            parts[#parts + 1] = segment.text
        end
        if Util.RunHook("PLib.Chat.Show", ns, key, args, parts) == true then return end
        chat.AddText(unpack(parts))
    end

    Net.Receive("p_lib.chat", function(data)
        Chat.Show(data.ns, data.key, data.args)
    end)
end
