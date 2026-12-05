local Effects = { materials = {}, emitters = {}, overlays = {} }
PLib.Effects = Effects

function Effects.Material(name, shader, params)
    local key = name .. "|" .. shader
    local mat = Effects.materials[key]
    if mat then return mat end
    mat = CreateMaterial("p_lib_" .. name, shader, params or {})
    Effects.materials[key] = mat
    return mat
end

function Effects.Additive(name, texture)
    return Effects.Material(name, "UnlitGeneric", {
        ["$basetexture"] = texture,
        ["$additive"] = 1,
        ["$vertexcolor"] = 1,
        ["$vertexalpha"] = 1,
        ["$translucent"] = 1,
    })
end

local function emitter(material)
    local e = Effects.emitters[material]
    if e and e:IsValid() then return e end
    e = ParticleEmitter(Vector(0, 0, 0), false)
    Effects.emitters[material] = e
    return e
end

function Effects.Burst(pos, spec)
    spec = spec or {}
    local material = spec.material or "sprites/light_glow02_add"
    local e = emitter(material)
    if not e then return end
    e:SetPos(pos)
    local color = spec.color or Color(255, 220, 140)
    local speed = spec.speed or 120
    for _ = 1, math.min(spec.count or 24, 200) do
        local p = e:Add(material, pos)
        if p then
            p:SetVelocity(VectorRand() * speed)
            p:SetDieTime(spec.life or 0.8)
            p:SetStartAlpha(255)
            p:SetEndAlpha(0)
            p:SetStartSize(spec.startSize or 8)
            p:SetEndSize(spec.endSize or 0)
            p:SetColor(color.r, color.g, color.b)
            p:SetGravity(spec.gravity or Vector(0, 0, -200))
            p:SetAirResistance(spec.airResistance or 40)
        end
    end
end

local function drawOverlays()
    local now = CurTime()
    local w, h = ScrW(), ScrH()
    for id, overlay in pairs(Effects.overlays) do
        local t = (now - overlay.started) / overlay.duration
        if t >= 1 then
            Effects.overlays[id] = nil
        else
            local alpha = math.floor(overlay.color.a * (1 - t))
            if overlay.kind == "flash" then
                surface.SetDrawColor(overlay.color.r, overlay.color.g, overlay.color.b, alpha)
                surface.DrawRect(0, 0, w, h)
            else
                local band = math.floor(math.min(w, h) * overlay.size)
                for i = 0, 7 do
                    local a = math.floor(alpha * (1 - i / 8) / 2)
                    surface.SetDrawColor(overlay.color.r, overlay.color.g, overlay.color.b, a)
                    local step = math.floor(band * i / 8)
                    local thickness = math.max(1, math.floor(band / 8))
                    surface.DrawRect(0, step, w, thickness)
                    surface.DrawRect(0, h - step - thickness, w, thickness)
                    surface.DrawRect(step, 0, thickness, h)
                    surface.DrawRect(w - step - thickness, 0, thickness, h)
                end
            end
        end
    end
    if next(Effects.overlays) == nil then hook.Remove("HUDPaintBackground", "PLib.Effects") end
end

local function overlay(id, data)
    data.started = CurTime()
    Effects.overlays[id] = data
    hook.Add("HUDPaintBackground", "PLib.Effects", drawOverlays)
end

function Effects.Flash(color, duration)
    overlay("flash", { kind = "flash", color = color or Color(255, 255, 255, 180), duration = duration or 0.4 })
end

function Effects.Vignette(color, duration, size)
    overlay("vignette", { kind = "vignette", color = color or Color(0, 0, 0, 200), duration = duration or 1.5, size = size or 0.18 })
end
