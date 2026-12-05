local A = PLib.Get("p_lib_lab")
local Web = PLib.Web

Web.RegisterApp("p_lib_lab.screen", { namespaces = { "p_lib_lab" } })

A.ScreenHandlers = {
    press = { fn = function() return A.Net.RequestAsync("screen_press") end },
}

function A.ScreenReady(view, ent)
    local history = {}
    local name = "p_lib_lab.screen." .. view.id
    local function tick()
        if not Web.active[view] or not IsValid(ent) then return timer.Remove(name) end
        history[#history + 1] = math.floor(1 / math.max(FrameTime(), 0.001))
        if #history > 30 then table.remove(history, 1) end
        view:Patch({
            time = os.date("%H:%M:%S"),
            players = player.GetCount(),
            map = game.GetMap(),
            fps = history,
            entity = ent:EntIndex(),
        })
    end
    tick()
    timer.Create(name, 1, 0, tick)
end

A.Commands.Add("gallery_charts", {
    realm = "client",
    privilege = "use",
    help = "commands.gallery",
    run = function()
        local frame = A.Gallery.Open()
        A.Gallery.tabs:SetActive("charts")
        return frame
    end,
})
