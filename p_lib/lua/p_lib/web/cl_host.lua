local Web = PLib.Web
local Serialize, Schema, Util, Config = PLib.Serialize, PLib.Schema, PLib.Util, PLib.Config

local View = {}
View.__index = View
Web.View = View

Web.active = {}
Web.pool = {}

local MAX_MESSAGE = 65536
-- SetHTML sends the page base64-encoded in an asset:// URL and Chromium caps URLs at 2 MB:
-- measured in game, 1 MB of HTML loads (0.4 to 1.5 s), 2 MB never does.
Web.MAX_PAGE = 1400 * 1024
local TYPE_PATTERN = "^[%a][%w_%.]*$"
local FLUSH_HOOK = "PLib.Web.Flush"
local RUNTIME = "p_lib.runtime"
local nextId = 0

local function kebab(name)
    return (string.gsub(name, "%u", function(c) return "-" .. string.lower(c) end))
end

function Web.Supported()
    if not Config.Get("p_lib.webEnabled") then return false, "disabled" end
    if PLib.Prefs.Get("p_lib_web_disable") then return false, "player" end
    if Web.awesomium then return false, "awesomium" end
    if not vgui.GetControlTable("DHTML") then return false, "missing" end
    if not Web.HasBundle(RUNTIME) then return false, "runtime" end
    return true
end

function Web.CSP()
    local images = "asset: data:"
    for _, host in ipairs(Config.Get("p_lib.webImageHosts")) do
        if Web.ValidHost(host) then images = images .. " https://" .. host end
    end
    return "default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src " .. images
        .. "; font-src asset: data:; media-src asset: data:; connect-src 'none'; frame-src 'none'; form-action 'none'; base-uri 'none'"
end

local FONT_FILES = {
    { "sairasemicondensed-regular.ttf", 400 },
    { "sairasemicondensed-medium.ttf", 500 },
    { "sairasemicondensed-semibold.ttf", 600 },
    { "sairasemicondensed-bold.ttf", 700 },
}

function Web.TokensCSS()
    local parts = {}
    for _, font in ipairs(FONT_FILES) do
        parts[#parts + 1] = string.format("@font-face{font-family:'PLib Saira';src:url('asset://garrysmod/resource/fonts/%s');font-weight:%d;}", font[1], font[2])
    end
    local vars = {}
    local UI = PLib.UI
    local theme = UI and UI.Theme and UI.Theme.Get()
    if theme then
        for name, c in pairs(theme.colors) do
            vars[#vars + 1] = string.format("--pl-%s:rgba(%d,%d,%d,%.3f);", kebab(name), c.r, c.g, c.b, (c.a or 255) / 255)
        end
        vars[#vars + 1] = string.format("--pl-radius:%dpx;", UI.S(theme.radius))
        for size, px in pairs(theme.fontSizes) do vars[#vars + 1] = string.format("--pl-font-%s:%dpx;", size, UI.S(px)) end
        vars[#vars + 1] = string.format("--pl-scale:%.4f;", UI.scale)
        parts[#parts + 1] = string.format("html{font-size:%dpx;}", UI.S(16))
    end
    table.sort(vars)
    parts[#parts + 1] = ":root{" .. table.concat(vars) .. "}"
    return table.concat(parts)
end

local function safeScript(text)
    return (string.gsub(text or "", "</([sS][cC][rR][iI][pP][tT])", "<\\/%1"))
end

local function safeStyle(text)
    return (string.gsub(text or "", "</([sS][tT][yY][lL][eE])", "<\\/%1"))
end

function Web.Page(app)
    local runtime = Web.Bundle(RUNTIME) or ""
    local runtimeCss = Web.Bundle(RUNTIME .. "@css") or ""
    local appJs = app and Web.Bundle(app.bundle) or ""
    local appCss = app and Web.Bundle(app.bundle .. "@css") or ""
    return "<!DOCTYPE html><html><head><meta charset=\"utf-8\"><meta http-equiv=\"Content-Security-Policy\" content=\"" .. Web.CSP() .. "\">"
        .. "<style>" .. safeStyle(runtimeCss) .. "</style><style id=\"plib-tokens\">" .. safeStyle(Web.TokensCSS()) .. "</style>"
        .. "<style>" .. safeStyle(appCss) .. "</style></head><body><div id=\"app\"></div>"
        .. "<script>" .. safeScript(runtime) .. "</script><script>" .. safeScript(appJs) .. "</script></body></html>"
end

local function phrasesFor(namespaces)
    local I18n = PLib.I18n
    local code = I18n.GetLanguage()
    local out = {}
    local function add(source, ns)
        if not source then return end
        local prefix = ns .. "."
        for key, value in pairs(source) do
            if string.sub(key, 1, #prefix) == prefix and out[key] == nil and value ~= "" then out[key] = value end
        end
    end
    for _, ns in ipairs(namespaces) do
        add(I18n.phrases[code], ns)
        local short = string.match(code, "^(%a+)[%-_]")
        if short then add(I18n.phrases[short], ns) end
        add(I18n.phrases[I18n.ServerLanguage()], ns)
        add(I18n.phrases.en, ns)
    end
    return out, code
end

Web.PhrasesFor = phrasesFor

local function ensureFlush()
    hook.Add("Think", FLUSH_HOOK, Web.Flush)
end

function Web.Flush()
    local pending = false
    for view in pairs(Web.active) do
        if not IsValid(view.panel) then
            view:Close()
        elseif view.ready and #view.outbox > 0 then
            local batch = view.outbox
            view.outbox = {}
            view.sets = {}
            local js, err = Serialize.ToJS(batch)
            if js then
                view.panel:RunJavascript("window.__plib&&__plib.recv(" .. js .. ");")
                view.sentBatches = view.sentBatches + 1
            else
                PLib.Log.Error("web view %s: could not encode a batch (%s)", view.app.id, tostring(err))
            end
        elseif #view.outbox > 0 then
            pending = true
        end
    end
    if not pending then hook.Remove("Think", FLUSH_HOOK) end
end

local function push(view, op)
    view.outbox[#view.outbox + 1] = op
    ensureFlush()
end

function View:Set(path, value)
    assert(type(path) == "string" and string.find(path, "^[%w_%.]+$"), "View:Set: invalid path")
    local index = self.sets[path]
    if index and self.outbox[index] and self.outbox[index].path == path then
        self.outbox[index].value = value
        return self
    end
    push(self, { op = "set", path = path, value = value })
    self.sets[path] = #self.outbox
    return self
end

function View:Patch(values)
    for key, value in pairs(values) do self:Set(key, value) end
    return self
end

function View:Emit(event, data)
    push(self, { op = "event", name = event, data = data })
    return self
end

function View:Handle(kind, schema, fn)
    assert(type(kind) == "string" and string.find(kind, TYPE_PATTERN), "View:Handle: invalid message type")
    assert(type(fn) == "function", "View:Handle: handler required")
    if schema ~= nil then Schema.Validate(schema, "web message " .. kind) end
    self.handlers[kind] = { schema = schema, fn = fn }
    return self
end

function View:SetPaused(paused)
    push(self, { op = "pause", value = paused == true })
end

function View:IsReady()
    return self.ready == true
end

local function reject(view, reason)
    view.rejected = view.rejected + 1
    PLib.Log.Debug("web view %s rejected a message: %s", view.app.id, reason)
    Util.RunHook("PLib.Web.OnRejected", view, reason)
end

local internal = {}

function internal._ready(view, data)
    if type(data) == "table" and type(data.ua) == "string" and string.find(data.ua, "Awesomium", 1, true) then Web.awesomium = true end
    view.ua = type(data) == "table" and Util.Utf8Truncate(tostring(data.ua or ""), 200) or ""
    view.mounted = true
    if view.onReady then Util.Protect("web view ready callback", view.onReady, view) end
end

function internal._portal(view, data)
    if Web.UpdatePortals then Web.UpdatePortals(view, data) end
end

function internal._error(view, data)
    if type(data) ~= "table" then return end
    PLib.Log.Warn("web view %s: %s", view.app.id, Util.Utf8Truncate(tostring(data.text or "?"), 300))
end

function View:Receive(text)
    if not Web.active[self] then return end
    if type(text) ~= "string" then return reject(self, "type") end
    if #text > MAX_MESSAGE then return reject(self, "size") end
    if not self.limiter:Take(self) then return reject(self, "rate") end
    local msg = Serialize.DecodeJSON(text, { maxBytes = MAX_MESSAGE, maxDepth = 12, maxNodes = 4000 })
    if type(msg) ~= "table" or type(msg.t) ~= "string" then return reject(self, "envelope") end
    local id = msg.id
    if id ~= nil and (type(id) ~= "number" or id % 1 ~= 0 or id < 1 or id > 2147483647) then return reject(self, "id") end
    local fn = internal[msg.t]
    if fn then return fn(self, msg.d) end
    local handler = self.handlers[msg.t]
    if not handler then return reject(self, "unknown type " .. Util.Utf8Truncate(msg.t, 32)) end
    local data = msg.d
    if handler.schema then
        local ok, clean = Schema.Check(handler.schema, data)
        if not ok then
            if id then push(self, { op = "reply", id = id, ok = false, error = "invalid" }) end
            return reject(self, "invalid " .. msg.t .. ": " .. tostring(clean))
        end
        data = clean
    end
    local ok, result = xpcall(handler.fn, debug.traceback, self, data)
    if not ok then
        PLib.Log.Error("web handler %s failed: %s", msg.t, result)
        if id then push(self, { op = "reply", id = id, ok = false, error = "failed" }) end
        return
    end
    if not id then return end
    if type(result) == "table" and type(result.Then) == "function" and result.IsPending then
        result:Then(function(value)
            if Web.active[self] then push(self, { op = "reply", id = id, ok = true, data = value }) end
        end, function(err)
            if Web.active[self] then push(self, { op = "reply", id = id, ok = false, error = type(err) == "string" and Util.Utf8Truncate(err, 120) or "failed" }) end
        end)
        return
    end
    push(self, { op = "reply", id = id, ok = true, data = result })
end

local function initPayload(view)
    local phrases, code = phrasesFor(view.namespaces)
    return {
        app = view.app.id,
        view = view.id,
        lang = code,
        phrases = Serialize.Object(phrases),
        state = view.initialState or Serialize.Object({}),
        motion = not PLib.UI or PLib.UI.MotionEnabled(),
    }
end

local function connect(view)
    local panel = view.panel
    panel:AddFunction("plib", "send", function(text)
        if Web.active[view] then view:Receive(text) end
    end)
    local js, err = Serialize.ToJS(initPayload(view))
    if not js then
        PLib.Log.Error("web view %s: invalid initial state (%s)", view.app.id, tostring(err))
        js = "{}"
    end
    panel:RunJavascript("window.__plib&&__plib.connect(" .. js .. ");")
    view.ready = true
    ensureFlush()
end

local function makePanel(parent)
    local panel = vgui.Create("DHTML", parent)
    if panel.SetAllowLua then panel:SetAllowLua(false) end
    panel:SetMouseInputEnabled(true)
    panel:SetKeyboardInputEnabled(true)
    function panel:ConsoleMessage(msg, _, line, severity)
        if severity == "error" and PLib.DebugEnabled() then PLib.Log.Debug("web console: %s (line %s)", tostring(msg), tostring(line)) end
    end
    function panel:OnBeginLoadingDocument(url)
        local allowed = string.sub(url or "", 1, 13) == "asset://html/" or url == "about:blank" or self.devURL ~= nil
        if not allowed and self.StopLoading then
            self:StopLoading()
            PLib.Log.Warn("blocked navigation to %s", Util.Utf8Truncate(tostring(url), 120))
        end
    end
    return panel
end

local function prewarm()
    if not Web.Supported() then return end
    while #Web.pool < Config.Get("p_lib.webPool") do
        local panel = makePanel()
        panel:SetVisible(false)
        panel:SetSize(64, 64)
        panel.pooled = true
        panel.OnDocumentReady = function(self) self.pageReady = true end
        panel:SetHTML(Web.Page(nil))
        Web.pool[#Web.pool + 1] = panel
    end
end

Web.Prewarm = prewarm

local function takePooled()
    for i = #Web.pool, 1, -1 do
        local panel = Web.pool[i]
        table.remove(Web.pool, i)
        if IsValid(panel) and panel.pageReady then return panel end
        if IsValid(panel) then panel:Remove() end
    end
end

local function devURL()
    local url = PLib.Prefs.Get("p_lib_web_dev") or ""
    if url == "" then return nil end
    local developer = GetConVar("developer")
    if not developer or developer:GetInt() <= 0 then return nil end
    if string.find(url, "^http://localhost:%d+/") or string.find(url, "^http://127%.0%.0%.1:%d+/") then return url end
    return nil
end

function Web.Open(appId, opts)
    opts = opts or {}
    local app = Web.apps[appId]
    assert(app, "Web.Open: unknown app " .. tostring(appId))
    nextId = nextId + 1
    local view = setmetatable({
        id = nextId,
        app = app,
        handlers = {},
        outbox = {},
        sets = {},
        rejected = 0,
        sentBatches = 0,
        limiter = PLib.RateLimit.New(opts.burst or 240, opts.rate or 120),
        namespaces = { "p_lib" },
        onReady = opts.onReady,
        onClose = opts.onClose,
        initialState = opts.state,
        opened = SysTime(),
    }, View)
    for _, ns in ipairs(app.namespaces) do view.namespaces[#view.namespaces + 1] = ns end
    for _, ns in ipairs(opts.namespaces or {}) do view.namespaces[#view.namespaces + 1] = ns end
    for kind, handler in pairs(opts.handlers or {}) do view:Handle(kind, handler.schema, handler.fn) end
    local supported, reason = Web.Supported()
    if supported and not Web.HasBundle(app.bundle) then supported, reason = false, "bundle" end
    local page = supported and Web.Page(app)
    if page and #page > Web.MAX_PAGE then
        PLib.Log.Error("web app %s is too large (%d KB, %d KB max): load data with view:Set after opening", app.id, math.floor(#page / 1024), math.floor(Web.MAX_PAGE / 1024))
        supported, reason = false, "size"
    end
    if not supported then
        view.fallback = true
        view.reason = reason
        if opts.fallback and opts.parent then view.panel = opts.fallback(opts.parent, view) end
        return view
    end
    Web.active[view] = true
    local dev = devURL()
    local panel = (not dev) and takePooled() or nil
    if panel then
        panel:SetParent(opts.parent)
        panel:SetVisible(true)
        panel.pooled = false
        view.pooled = true
        local css, js = Web.Bundle(app.bundle .. "@css") or "", Web.Bundle(app.bundle)
        panel:RunJavascript("window.__plib&&__plib.addStyle(" .. Serialize.ToJS(css) .. ");")
        panel:RunJavascript(js)
        view.panel = panel
        connect(view)
        timer.Simple(1, prewarm)
    else
        panel = makePanel(opts.parent)
        view.panel = panel
        panel.OnDocumentReady = function() if Web.active[view] and not view.ready then connect(view) end end
        if dev then
            panel.devURL = dev
            panel:OpenURL(dev .. (string.find(dev, "?", 1, true) and "&" or "?") .. "gmod=1&app=" .. app.id)
        else
            panel:SetHTML(page)
        end
    end
    -- the panel often goes away with its parent frame, nobody calls Close then
    local onRemove = panel.OnRemove
    panel.OnRemove = function(self, ...)
        if self.plibView == view then view:Close(true) end
        if onRemove then return onRemove(self, ...) end
    end
    panel.plibView = view
    if opts.parent then panel:Dock(opts.dock or FILL) end
    if opts.w then panel:SetSize(opts.w, opts.h) end
    if opts.x then panel:SetPos(opts.x, opts.y) end
    return view
end

function View:Close(removing)
    if self.closed then return end
    if not Web.active[self] and not self.fallback then return end
    self.closed = true
    Web.active[self] = nil
    if Web.ClearPortals then Web.ClearPortals(self) end
    local panel = self.panel
    self.panel = nil
    if self.onClose then Util.Protect("web view close callback", self.onClose, self) end
    if not removing and IsValid(panel) then panel:Remove() end
end

hook.Add("PLib.Ready", "PLib.Web.Prewarm", function()
    timer.Simple(3, prewarm)
end)

PLib.Config.OnChanged("p_lib.webPool", "PLib.Web.Pool", function()
    while #Web.pool > Config.Get("p_lib.webPool") do
        local panel = table.remove(Web.pool)
        if IsValid(panel) then panel:Remove() end
    end
    prewarm()
end)

local function broadcast(build)
    for view in pairs(Web.active) do
        if view.ready then push(view, build(view)) end
    end
end

function Web.RefreshTokens()
    local css = Web.TokensCSS()
    broadcast(function() return { op = "tokens", css = css } end)
end

function Web.RefreshPhrases()
    broadcast(function(view)
        local phrases, code = phrasesFor(view.namespaces)
        return { op = "phrases", lang = code, phrases = Serialize.Object(phrases) }
    end)
end

if PLib.UI and PLib.UI.On then
    PLib.UI.On("ThemeChanged", "PLib.Web", Web.RefreshTokens)
    PLib.UI.On("ScaleChanged", "PLib.Web", Web.RefreshTokens)
end

cvars.AddChangeCallback("p_lib_language", function()
    timer.Simple(0, Web.RefreshPhrases)
end, "PLib.Web")
