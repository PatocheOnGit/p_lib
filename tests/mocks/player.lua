local FakePlayer = {}
FakePlayer.__index = FakePlayer

local M3 = require("mocks.math3d")

function FakePlayer:GetPos() return self.pos end
function FakePlayer:SetPos(pos) self.pos = M3.Vector(pos.x, pos.y, pos.z) end
function FakePlayer:EyePos() return self.pos + M3.Vector(0, 0, 64) end
function FakePlayer:GetAimVector() return M3.Vector(1, 0, 0) end
function FakePlayer:Alive() return true end
function FakePlayer:IsWorld() return false end
function FakePlayer:OBBMaxs() return M3.Vector(16, 16, 72) end
function FakePlayer:WorldSpaceCenter() return self.pos + M3.Vector(0, 0, 36) end

function FakePlayer:GetInfoNum(name, default)
    local client = self.world.clients[self]
    local cv = client and client.env.GetConVar(name)
    return cv and tonumber(cv:GetString()) or default
end

function FakePlayer.new(world, opts)
    return setmetatable({
        pos = M3.Vector(0, 0, 0),
        world = world,
        name = opts.name or "Player",
        steamid64 = opts.steamid64,
        group = opts.group or "user",
        bot = opts.bot == true,
        valid = true,
        messages = {},
        console = {},
    }, FakePlayer)
end

function FakePlayer:IsValid() return self.valid end
function FakePlayer:IsPlayer() return true end
function FakePlayer:IsBot() return self.bot end
function FakePlayer:GetActiveWeapon() return self.weapon or self.world.server.env.NULL end
function FakePlayer:IsMuted() return self.muted == true end
function FakePlayer:SetMuted(muted) self.muted = muted == true end
function FakePlayer:IsSpeaking() return false end
function FakePlayer:ShowProfile() end
function FakePlayer:Nick() return self.name end
function FakePlayer:Team() return self.team or 1001 end
function FakePlayer:Health() return self.health or 100 end
function FakePlayer:SetHealth(v) self.health = v end
function FakePlayer:GetMaxHealth() return 100 end
function FakePlayer:Ping() return self.bot and 0 or 30 end
function FakePlayer:Name() return self.name end
function FakePlayer:SteamID64() return self.steamid64 end
function FakePlayer:UserID() return self.userid end
function FakePlayer:EntIndex() return self.index end
function FakePlayer:GetUserGroup() return self.group end
function FakePlayer:SetUserGroup(group) self.group = group end
function FakePlayer:IsUserGroup(group) return self.group == group end

function FakePlayer:SteamID()
    local id = tonumber(string.sub(self.steamid64, 8)) - 7960265728
    return string.format("STEAM_0:%d:%d", id % 2, math.floor(id / 2))
end

function FakePlayer:IsSuperAdmin() return self.world:GroupRoot(self.group) == "superadmin" end

function FakePlayer:IsAdmin()
    local root = self.world:GroupRoot(self.group)
    return root == "admin" or root == "superadmin"
end

function FakePlayer:ChatPrint(text) self.messages[#self.messages + 1] = text end
function FakePlayer:PrintMessage(_, text) self.console[#self.console + 1] = text end

function FakePlayer:__tostring()
    return string.format("Player [%d][%s]", self.index or 0, self.name)
end

return FakePlayer
