local M3 = require("mocks.math3d")

local FakeEntity = {}
FakeEntity.__index = FakeEntity

function FakeEntity.new(world, class)
    return setmetatable({ world = world, class = class, valid = true, pos = M3.Vector(0, 0, 0), removers = {}, frozen = false }, FakeEntity)
end

function FakeEntity:IsValid() return self.valid end
function FakeEntity:IsPlayer() return false end
function FakeEntity:IsWorld() return false end
function FakeEntity:IsDormant() return self.dormant == true end
function FakeEntity:GetClass() return self.class end
function FakeEntity:EntIndex() return self.index end
function FakeEntity:SetModel(model) self.model = model end
function FakeEntity:GetModel() return self.model end
function FakeEntity:SetPos(pos) self.pos = M3.Vector(pos.x, pos.y, pos.z) end
function FakeEntity:GetPos() return self.pos end
function FakeEntity:SetAngles(ang) self.ang = ang end
function FakeEntity:Spawn() self.spawned = true end
function FakeEntity:Activate() end
function FakeEntity:OBBMins() return M3.Vector(-16, -16, 0) end
function FakeEntity:OBBMaxs() return M3.Vector(16, 16, 32) end
function FakeEntity:WorldSpaceCenter() return self.pos + M3.Vector(0, 0, 16) end
function FakeEntity:CallOnRemove(name, fn) self.removers[name] = fn end

function FakeEntity:GetPhysicsObject()
    local ent = self
    return {
        IsValid = function() return true end,
        EnableMotion = function(_, on) ent.frozen = not on end,
    }
end

function FakeEntity:Remove()
    if not self.valid then return end
    self.valid = false
    for _, fn in pairs(self.removers) do fn(self) end
    self.world.entities[self.index] = nil
end

return FakeEntity
