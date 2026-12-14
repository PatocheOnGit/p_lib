local fs = require("fs")

local function stub(name, overrides)
    local t = overrides or {}
    return setmetatable(t, {
        __index = function(tbl, key)
            local fn = function() end
            rawset(tbl, key, fn)
            return fn
        end,
        __tostring = function() return "stub:" .. name end,
    })
end

return function(realm, base)
    local env = base
    local world = realm.world
    local currentFont

    base.ScrW = function() return world.screen[1] end
    base.ScrH = function() return world.screen[2] end

    base.TEXT_ALIGN_LEFT, base.TEXT_ALIGN_CENTER, base.TEXT_ALIGN_RIGHT = 0, 1, 2
    base.TEXT_ALIGN_TOP, base.TEXT_ALIGN_BOTTOM = 3, 4
    base.MOUSE_LEFT, base.MOUSE_RIGHT, base.MOUSE_MIDDLE = 107, 108, 109
    base.KEY_ESCAPE, base.KEY_ENTER = 70, 64
    base.NOTIFY_GENERIC, base.NOTIFY_ERROR, base.NOTIFY_UNDO, base.NOTIFY_HINT, base.NOTIFY_CLEANUP = 0, 1, 2, 3, 4

    base.Lerp = function(t, a, b) return a + (b - a) * t end

    base.surface = stub("surface", {
        CreateFont = function(name, data) realm.fonts[name] = data end,
        SetFont = function(name) currentFont = name end,
        GetTextSize = function(text)
            local font = realm.fonts[currentFont]
            local size = font and font.size or 16
            return math.floor(#tostring(text) * size * 0.5), size
        end,
        PlaySound = function(path) realm.sounds[#realm.sounds + 1] = path end,
    })
    base.draw = stub("draw")
    base.render = stub("render")
    base.cam = stub("cam")
    base.EyeAngles = function() return base.Angle(0, 0, 0) end
    base.input = stub("input", { IsKeyDown = function() return false end, IsMouseDown = function() return false end })
    base.gui = stub("gui", { MouseX = function() return 0 end, MouseY = function() return 0 end, MousePos = function() return 0, 0 end, ScreenToVector = function() return base.Vector(1, 0, 0) end })
    local phrases = {}
    base.language = { GetPhrase = function(token) return phrases[token] or token end, Add = function(token, text) phrases[token] = text end }
    base.http = {
        Fetch = function(url, ok, fail)
            local respond = world.httpClient
            env.timer.Simple(0.05, function()
                if not respond then return fail("offline") end
                local body, code = respond(url)
                if body then ok(body, #body, {}, code or 200) else fail(code or "failed") end
            end)
        end,
    }

    local cookies = {}
    base.cookie = {
        GetString = function(key, default) return cookies[key] or default end,
        GetNumber = function(key, default) return tonumber(cookies[key]) or default end,
        Set = function(key, value) cookies[key] = value ~= nil and tostring(value) or nil end,
        Delete = function(key) cookies[key] = nil end,
    }

    base.notification = {
        AddLegacy = function(text, kind, length) realm.legacy[#realm.legacy + 1] = { text = text, kind = kind, length = length } end,
        AddProgress = function() end,
        Kill = function() end,
    }

    local function materialExists(path)
        if path:find("^icon16/") or path:find("^pp/") or path:find("^vgui/") then return true end
        return world.contentMounted and fs.exists(world.contentRoot .. "materials/" .. path)
    end

    base.Material = function(path)
        local exists = materialExists(path)
        return {
            path = path,
            IsError = function() return not exists end,
            GetName = function() return path end,
            SetFloat = function() end,
            Recompute = function() end,
        }
    end

    base.CreateMaterial = function(name) return base.Material(name) end

    realm.panels = {}
    base.vgui = {
        Register = function(name, tbl, baseName)
            tbl.Base = baseName
            realm.panels[name] = tbl
            return tbl
        end,
        GetControlTable = function(name) return realm.panels[name] end,
        Create = function(name, parent) return realm.createPanel(name, parent) end,
        GetWorldPanel = function() return realm.worldPanel end,
        GetHoveredPanel = function() return realm.hoveredPanel end,
    }

    local function noop() end
    local base = {}
    function base:IsValid() return self._valid end
    function base:Remove()
        self._valid = false
        local parent = self._parent
        if parent then
            for i, child in ipairs(parent._children) do
                if child == self then table.remove(parent._children, i) break end
            end
        end
        if self.OnRemove then self:OnRemove() end
        for i = #self._children, 1, -1 do
            local child = self._children[i]
            if child and child._valid then child:Remove() end
        end
    end
    function base:Clear()
        for i = #self._children, 1, -1 do self._children[i]:Remove() end
    end
    function base:SetSize(w, h) self._w, self._h = w, h end
    function base:GetSize() return self._w, self._h end
    function base:SetWide(w) self._w = w end
    function base:SetTall(h) self._h = h end
    function base:GetWide() return self._w end
    function base:GetTall() return self._h end
    function base:SetPos(x, y) self._x, self._y = x, y end
    function base:GetPos() return self._x, self._y end
    function base:SetVisible(v) self._visible = v == true end
    function base:IsVisible() return self._visible end
    function base:GetChildren() return self._children end
    function base:GetParent() return self._parent end
    function base:SetParent(parent)
        local old = self._parent
        if old then
            for i, child in ipairs(old._children) do
                if child == self then table.remove(old._children, i) break end
            end
        end
        self._parent = parent
        if parent then parent._children[#parent._children + 1] = self end
    end
    function base:IsHovered() return realm.hoveredPanel == self end
    function base:IsEnabled() return self._enabled ~= false end
    function base:SetEnabled(v) self._enabled = v ~= false end
    function base:LocalToScreen(x, y) return (self._x or 0) + (x or 0), (self._y or 0) + (y or 0) end
    function base:Add(name) return realm.createPanel(name, self) end
    function base:InvalidateLayout(now) if now and self.PerformLayout then self:PerformLayout(self._w, self._h) end end
    function base:GetValue() return self._value or "" end
    function base:SetValue(v)
        self._value, self._text = v, type(v) == "string" and v or self._text
        if self.OnValueChange then self:OnValueChange(v) end
    end
    function base:GetText() return self._text or "" end
    function base:SetText(v) self._text, self._value = v, v end
    function base:CursorPos() return realm.cursor and realm.cursor[1] or 0, realm.cursor and realm.cursor[2] or 0 end
    function base:GetClassName() return self._class end
    function base:SetAlpha(a) self._alpha = a end
    function base:GetAlpha() return self._alpha or 255 end
    function base:AlphaTo(alpha, duration, delay, callback)
        env.timer.Simple((duration or 0) + (delay or 0), function()
            self._alpha = alpha
            if callback then callback({}, self) end
        end)
    end

    local function lookup(name, key)
        local guard = 0
        while name and guard < 16 do
            local tbl = realm.panels[name]
            if not tbl then return nil end
            local value = rawget(tbl, key)
            if value ~= nil then return value end
            name = tbl.Base
            guard = guard + 1
        end
    end

    function realm.createPanel(name, parent)
        local panel = { _class = name, _children = {}, _valid = true, _visible = true, _w = 0, _h = 0, _x = 0, _y = 0 }
        setmetatable(panel, {
            __index = function(_, key)
                if type(key) == "string" and key:sub(1, 1) == "_" then return nil end
                local value = lookup(name, key)
                if value ~= nil then return value end
                if base[key] then return base[key] end
                if type(key) == "string" and key:find("^Get%u") then
                    return function(self)
                        local child = rawget(self, "_stub_" .. key)
                        if not child then
                            child = realm.createPanel("Panel", false)
                            rawset(self, "_stub_" .. key, child)
                        end
                        return child
                    end
                end
                if type(key) == "string" and key:find("^%u") then return noop end
                return nil
            end,
        })
        realm.created[#realm.created + 1] = panel
        if parent ~= false then panel:SetParent(parent or realm.worldPanel) end
        local chain, current, guard = {}, name, 0
        while current and realm.panels[current] and guard < 16 do
            table.insert(chain, 1, realm.panels[current])
            current = realm.panels[current].Base
            guard = guard + 1
        end
        for _, tbl in ipairs(chain) do
            local init = rawget(tbl, "Init")
            if init then init(panel) end
        end
        return panel
    end

    realm.panels.DScrollPanel = {
        Init = function(self)
            local bar = realm.createPanel("Panel", self)
            bar.btnGrip = realm.createPanel("Panel", bar)
            rawset(self, "_vbar", bar)
        end,
        GetVBar = function(self) return rawget(self, "_vbar") end,
        GetCanvas = function(self) return self end,
        AddItem = function(self, child) child:SetParent(self) end,
    }

    -- A DHTML without a browser: it records what Lua sends and plays the part of the p_lib runtime
    -- just enough to answer connect() with the _ready message.
    local function documentReady(self)
        env.timer.Simple(0.05, function()
            if self._valid and self.OnDocumentReady then self:OnDocumentReady(rawget(self, "_url") or "asset://html/") end
        end)
    end

    realm.panels.DHTML = {
        Init = function(self)
            rawset(self, "_functions", {})
            rawset(self, "_js", {})
            rawset(self, "_stopped", 0)
        end,
        SetHTML = function(self, html)
            rawset(self, "_html", html)
            rawset(self, "_url", "asset://html/")
            documentReady(self)
        end,
        OpenURL = function(self, url)
            rawset(self, "_url", url)
            if self.OnBeginLoadingDocument then self:OnBeginLoadingDocument(url) end
            documentReady(self)
        end,
        StopLoading = function(self) rawset(self, "_stopped", rawget(self, "_stopped") + 1) end,
        AddFunction = function(self, object, name, fn) rawget(self, "_functions")[object .. "." .. name] = fn end,
        RunJavascript = function(self, js)
            local list = rawget(self, "_js")
            list[#list + 1] = js
            local send = rawget(self, "_functions")["plib.send"]
            if send and js:find("__plib.connect(", 1, true) then
                env.timer.Simple(0, function()
                    if self._valid then send('{"t":"_ready","d":{"ua":"p_lib mock"}}') end
                end)
            end
        end,
        QueueJavascript = function(self, js) self:RunJavascript(js) end,
    }

    realm.created = {}
    realm.worldPanel = realm.createPanel("Panel", false)
    realm.worldPanel._w, realm.worldPanel._h = world.screen[1], world.screen[2]
end
