local UI = PLib.UI
local S, Draw, Theme = UI.S, UI.Draw, UI.Theme

local STEAM_SIZES = { 32, 64, 184 }

local function steamSize(px)
    for _, size in ipairs(STEAM_SIZES) do
        if size >= px then return size end
    end
    return 184
end

local PANEL = {}

function PANEL:Init()
    self.image = vgui.Create("AvatarImage", self)
    self.image:SetMouseInputEnabled(false)
end

function PANEL:SetPlayer(ply)
    self.ply, self.steamid = ply, nil
    self:Refresh()
end

function PANEL:SetSteamID(steamid64)
    self.ply, self.steamid = nil, steamid64
    self:Refresh()
end

function PANEL:Refresh()
    local size = steamSize(self:GetTall())
    if IsValid(self.ply) then
        self.image:SetPlayer(self.ply, size)
    elseif self.steamid then
        self.image:SetSteamID(self.steamid, size)
    end
end

function PANEL:PerformLayout(w, h)
    local border = S(2)
    self.image:SetPos(border, border)
    self.image:SetSize(w - border * 2, h - border * 2)
    self:Refresh()
end

function PANEL:Paint(w, h)
    Draw.Box(0, 0, w, h, Theme.Color("surfaceActive"), S(4))
end

vgui.Register("PLib.Avatar", PANEL, "Panel")
