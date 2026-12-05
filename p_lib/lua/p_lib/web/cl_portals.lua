local Web = PLib.Web
local Util = PLib.Util

local MAX_PORTALS = 64
local MODEL_PATTERN = "^models/[%w_%-/%.]+%.mdl$"

local KINDS = {}
Web.PortalKinds = KINDS

local function number(v, lo, hi)
    if type(v) ~= "number" or v ~= v then return nil end
    if v < lo then return lo end
    if v > hi then return hi end
    return math.floor(v + 0.5)
end

local function validModel(path)
    return type(path) == "string" and #path <= 160 and string.find(path, MODEL_PATTERN) ~= nil and not string.find(path, "..", 1, true)
end

Web.ValidModel = validModel

KINDS.avatar = {
    check = function(item)
        if not Util.IsSteamID64(item.sid) then return nil end
        return { sid = item.sid }
    end,
    create = function(parent)
        local panel = vgui.Create("AvatarImage", parent)
        panel:SetMouseInputEnabled(false)
        return panel
    end,
    apply = function(panel, props, w)
        local size = w <= 32 and 32 or (w <= 64 and 64 or 184)
        if panel.sid ~= props.sid or panel.size ~= size then
            panel.sid, panel.size = props.sid, size
            panel:SetSteamID(props.sid, size)
        end
    end,
}

KINDS.model = {
    check = function(item)
        if not validModel(item.model) then return nil end
        return { model = item.model, fov = number(item.fov, 10, 120) or 40, spin = item.spin == true }
    end,
    create = function(parent)
        local panel = vgui.Create("DModelPanel", parent)
        panel:SetMouseInputEnabled(false)
        function panel:LayoutEntity(ent)
            if self.spin then ent:SetAngles(Angle(0, RealTime() * 30 % 360, 0)) end
        end
        return panel
    end,
    apply = function(panel, props)
        panel.spin = props.spin
        panel:SetFOV(props.fov)
        if panel.modelPath ~= props.model then
            panel.modelPath = props.model
            panel:SetModel(props.model)
            local ent = panel:GetEntity()
            if IsValid(ent) then
                local mins, maxs = ent:GetRenderBounds()
                local center = (mins + maxs) * 0.5
                local radius = mins:Distance(maxs)
                panel:SetLookAt(center)
                panel:SetCamPos(center + Vector(radius * 0.9, radius * 0.9, radius * 0.4))
            end
        end
    end,
}

KINDS.spawnicon = {
    check = function(item)
        if not validModel(item.model) then return nil end
        return { model = item.model, skin = number(item.skin, 0, 32) or 0 }
    end,
    create = function(parent)
        local panel = vgui.Create("SpawnIcon", parent)
        panel:SetMouseInputEnabled(false)
        return panel
    end,
    apply = function(panel, props)
        if panel.modelPath ~= props.model or panel.skinIndex ~= props.skin then
            panel.modelPath, panel.skinIndex = props.model, props.skin
            panel:SetModel(props.model, props.skin)
        end
    end,
}

function Web.RegisterPortal(kind, spec)
    assert(type(kind) == "string" and string.find(kind, "^[%a][%w_]*$"), "Web.RegisterPortal: invalid kind")
    assert(type(spec) == "table" and type(spec.check) == "function" and type(spec.create) == "function" and type(spec.apply) == "function", "Web.RegisterPortal: check, create and apply required")
    KINDS[kind] = spec
end

function Web.ClearPortals(view)
    for _, portal in pairs(view.portals or {}) do
        if IsValid(portal.panel) then portal.panel:Remove() end
    end
    view.portals = {}
end

function Web.UpdatePortals(view, data)
    if type(data) ~= "table" or type(data.items) ~= "table" then return end
    local parent = view.panel
    if not IsValid(parent) then return end
    view.portals = view.portals or {}
    local seen, count = {}, 0
    local pw, ph = parent:GetSize()
    for _, item in ipairs(data.items) do
        count = count + 1
        if count > MAX_PORTALS then break end
        local kind = type(item) == "table" and KINDS[item.kind]
        local key = kind and type(item.k) == "string" and #item.k <= 64 and item.k
        local props = key and kind.check(item)
        local x, y = props and number(item.x, -4096, 8192), props and number(item.y, -4096, 8192)
        local w, h = props and number(item.w, 0, 2048), props and number(item.h, 0, 2048)
        if props and x and y and w and h and not seen[key] then
            seen[key] = true
            local portal = view.portals[key]
            if portal and portal.kind ~= item.kind then
                if IsValid(portal.panel) then portal.panel:Remove() end
                portal = nil
            end
            if not portal then
                portal = { kind = item.kind, panel = kind.create(parent) }
                view.portals[key] = portal
            end
            local panel = portal.panel
            local visible = item.v ~= false and w > 0 and h > 0 and x + w > 0 and y + h > 0 and x < pw and y < ph
            panel:SetVisible(visible)
            if visible then
                panel:SetPos(x, y)
                panel:SetSize(w, h)
                Util.Protect("web portal " .. item.kind, kind.apply, panel, props, w, h)
            end
        end
    end
    for key, portal in pairs(view.portals) do
        if not seen[key] then
            if IsValid(portal.panel) then portal.panel:Remove() end
            view.portals[key] = nil
        end
    end
end
