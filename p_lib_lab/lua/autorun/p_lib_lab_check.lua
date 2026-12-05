hook.Add("InitPostEntity", "p_lib_lab.check", function()
    if PLib and PLib.Get and PLib.Get("p_lib_lab") then return end
    local text = PLib and "p_lib Lab did not load: type p_lib status in the server console" or "p_lib Lab needs the p_lib addon to run"
    MsgC(Color(255, 90, 90), "[p_lib Lab] ", Color(255, 255, 255), text, "\n")
    if not SERVER then return end
    hook.Add("PlayerInitialSpawn", "p_lib_lab.check", function(ply)
        timer.Simple(10, function()
            if IsValid(ply) and ply:IsSuperAdmin() then ply:ChatPrint("[p_lib Lab] " .. text) end
        end)
    end)
end)
