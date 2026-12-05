local Integrations = PLib.Integrations

Integrations.Add("cppi", {
    priority = 10,
    detect = function() return istable(CPPI) end,
    provides = {
        owner = {
            Handles = function(ent) return ent == nil or isfunction(ent.CPPIGetOwner) end,
            Get = function(ent) return (ent:CPPIGetOwner()) end,
        },
    },
})

Integrations.Add("ulx", {
    priority = 40,
    detect = function() return istable(ulx) and istable(ULib) end,
    provides = {
        admin = { Name = function() return "ULX" end },
        spectate = {
            Start = CLIENT and function(target) RunConsoleCommand("ulx", "spectate", "$" .. target:SteamID()) end or nil,
        },
    },
})

Integrations.Add("sam", {
    priority = 40,
    detect = function() return istable(sam) and istable(sam.player) end,
    provides = {
        admin = { Name = function() return "SAM" end },
    },
})

Integrations.Add("sadmin", {
    priority = 40,
    detect = function() return istable(sAdmin) end,
    provides = {
        admin = { Name = function() return "sAdmin" end },
    },
})

Integrations.Add("xadmin", {
    priority = 40,
    detect = function() return istable(xAdmin) end,
    provides = {
        admin = { Name = function() return "xAdmin" end },
    },
})

Integrations.Add("fadmin", {
    priority = 20,
    detect = function() return istable(FAdmin) end,
    provides = {
        admin = { Name = function() return "FAdmin" end },
        spectate = {
            Start = CLIENT and function(target) RunConsoleCommand("FSpectate", tostring(target:UserID())) end or nil,
        },
    },
})
