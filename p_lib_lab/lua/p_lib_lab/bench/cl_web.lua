local A = PLib.Get("p_lib_lab")
local Bench, Async, Serialize = PLib.Bench, PLib.Async, PLib.Serialize

local Web = {}
A.WebBench = Web

local PNG_1x1 = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=="

local BRIDGE = [==[
window.__lab = { queue: [] };
function send(kind, data) {
    var text = JSON.stringify({ kind: kind, data: data });
    if (window.lab && window.lab.report) { window.lab.report(text); }
    else { console.log("PLIBLAB:" + text); }
}
function whenReady(fn) {
    var started = false;
    function go(via) { if (started) { return; } started = true; window.__labVia = via; fn(); }
    window.__labReady = function () { go("addfunction"); };
    setTimeout(function () { go("timeout"); }, 3000);
}
]==]

local function page(body, script, opts)
    opts = opts or {}
    local csp = opts.csp and ("<meta http-equiv=\"Content-Security-Policy\" content=\"" .. opts.csp .. "\">") or ""
    return "<!DOCTYPE html><html><head><meta charset=\"utf-8\">" .. csp
        .. "<style>html,body{margin:0;background:#161d28;color:#e6edf5;font:14px sans-serif;overflow:hidden}" .. (opts.css or "") .. "</style></head><body>"
        .. body .. "<script>" .. BRIDGE .. script .. "</script></body></html>"
end

local function open(html, opts)
    opts = opts or {}
    local p = Async.Promise()
    local panel = vgui.Create("DHTML", opts.parent)
    if not IsValid(panel) then
        p:Reject("DHTML unavailable")
        return p, nil
    end
    local w, h = opts.w or 480, opts.h or 320
    panel:SetSize(w, h)
    panel:SetPos(opts.x or 0, opts.y or 0)
    panel.created = SysTime()
    panel.handlers = opts.handlers or {}
    local function dispatch(text)
        local data = Serialize.DecodeJSON(text, { maxBytes = 2 * 1024 * 1024, maxNodes = 100000, maxDepth = 8 })
        if not data then return end
        local fn = panel.handlers[data.kind]
        if fn then PLib.Util.Protect("web bench " .. tostring(data.kind), fn, data.data, panel) end
        if data.kind == "done" and p:IsPending() then p:Resolve({ panel = panel, data = data.data }) end
    end
    local console = panel.ConsoleMessage
    function panel:ConsoleMessage(msg, ...)
        if type(msg) == "string" and string.sub(msg, 1, 8) == "PLIBLAB:" then return dispatch(string.sub(msg, 9)) end
        if console then return console(self, msg, ...) end
    end
    function panel:OnDocumentReady()
        self.ready = SysTime()
        self:AddFunction("lab", "report", function(text)
            if type(text) == "string" then dispatch(text) end
        end)
        for name, fn in pairs(opts.functions or {}) do self:AddFunction("lab", name, fn) end
        self:RunJavascript("window.__labReady && window.__labReady();")
    end
    panel:SetHTML(html)
    if opts.timeout ~= false then
        timer.Simple(opts.timeout or 20, function()
            if p:IsPending() then p:Reject("timeout") end
        end)
    end
    return p, panel
end

Web.Open, Web.Page = open, page

local function finish(name, promise, cleanup)
    return promise:Then(function(result)
        Bench.Report(name, result.data or result)
        if cleanup ~= false and IsValid(result.panel) then result.panel:Remove() end
        return result
    end, function(err)
        Bench.Report(name, { error = tostring(err) })
        error(err, 0)
    end)
end

local PROBE = [==[
whenReady(function () {
    var r = { ua: navigator.userAgent, via: window.__labVia, css: {}, js: {}, api: {} };
    var m = navigator.userAgent.match(/Chrome\/(\d+)/);
    r.chrome = m ? parseInt(m[1], 10) : 0;
    r.awesomium = /Awesomium/i.test(navigator.userAgent);
    function css(name, prop, value) { try { r.css[name] = !!(window.CSS && CSS.supports(prop, value)); } catch (e) { r.css[name] = false; } }
    function sel(name, selector) { try { r.css[name] = !!(window.CSS && CSS.supports("selector(" + selector + ")")); } catch (e) { r.css[name] = false; } }
    function js(name, code) { try { r.js[name] = !!(new Function(code))(); } catch (e) { r.js[name] = false; } }
    css("grid", "display", "grid");
    css("subgrid", "grid-template-columns", "subgrid");
    css("aspectRatio", "aspect-ratio", "1 / 1");
    css("inset", "inset", "0");
    css("backdropFilter", "backdrop-filter", "blur(4px)");
    css("colorMix", "color", "color-mix(in srgb, red, blue)");
    css("oklch", "color", "oklch(0.7 0.1 200)");
    css("containerType", "container-type", "inline-size");
    css("dvh", "height", "1dvh");
    css("contentVisibility", "content-visibility", "auto");
    css("accentColor", "accent-color", "red");
    css("overflowClip", "overflow", "clip");
    css("clamp", "width", "clamp(1px, 2vw, 3px)");
    sel("has", ":has(a)");
    sel("is", ":is(a)");
    sel("where", ":where(a)");
    sel("focusVisible", ":focus-visible");
    try {
        var f = document.createElement("div"); f.style.display = "flex"; f.style.rowGap = "1px";
        f.appendChild(document.createElement("div")); f.appendChild(document.createElement("div"));
        f.style.flexDirection = "column"; document.body.appendChild(f); r.css.flexGap = f.scrollHeight === 1; document.body.removeChild(f);
    } catch (e) { r.css.flexGap = false; }
    try { var s = document.createElement("style"); s.textContent = ".a{.b{color:red}}"; document.head.appendChild(s); r.css.nesting = s.sheet.cssRules.length > 0 && !!s.sheet.cssRules[0].cssRules; document.head.removeChild(s); } catch (e) { r.css.nesting = false; }
    try { var l = document.createElement("style"); document.head.appendChild(l); l.sheet.insertRule("@layer x {}", 0); r.css.layer = true; document.head.removeChild(l); } catch (e) { r.css.layer = false; }
    r.css.registerProperty = !!(window.CSS && CSS.registerProperty);
    js("optionalChaining", "var a = {b: 1}; return a?.b === 1;");
    js("nullish", "return (null ?? 2) === 2;");
    js("logicalAssign", "var a = null; a ??= 3; return a === 3;");
    js("privateFields", "class A { #x = 1; get() { return this.#x; } } return new A().get() === 1;");
    js("staticBlocks", "class A { static y; static { A.y = 1; } } return A.y === 1;");
    js("arrayAt", "return [1, 2].at(-1) === 2;");
    js("objectHasOwn", "return Object.hasOwn({a: 1}, 'a');");
    js("structuredClone", "return typeof structuredClone === 'function';");
    js("promiseAny", "return typeof Promise.any === 'function';");
    js("replaceAll", "return 'aa'.replaceAll('a', 'b') === 'bb';");
    js("weakRef", "return typeof WeakRef === 'function';");
    js("bigint", "return typeof BigInt === 'function';");
    js("asyncAwait", "return (async function () {}) instanceof Function;");
    js("modulesNomodule", "return 'noModule' in document.createElement('script');");
    r.api.resizeObserver = typeof ResizeObserver === "function";
    r.api.intersectionObserver = typeof IntersectionObserver === "function";
    r.api.customElements = !!window.customElements;
    r.api.shadowDom = !!document.body.attachShadow;
    r.api.webAnimations = typeof document.body.animate === "function";
    r.api.requestIdleCallback = typeof requestIdleCallback === "function";
    r.api.pluralRules = !!(window.Intl && Intl.PluralRules);
    try { r.api.intlFr = new Intl.NumberFormat("fr-FR").format(1234.5); } catch (e) { r.api.intlFr = "none"; }
    try { r.api.webgl = !!document.createElement("canvas").getContext("webgl"); } catch (e) { r.api.webgl = false; }
    try { r.api.webgl2 = !!document.createElement("canvas").getContext("webgl2"); } catch (e) { r.api.webgl2 = false; }
    r.api.offscreenCanvas = typeof OffscreenCanvas === "function";
    r.api.wasm = typeof WebAssembly === "object";
    try { localStorage.setItem("lab", "1"); r.api.localStorage = localStorage.getItem("lab") === "1"; } catch (e) { r.api.localStorage = false; }
    r.api.indexedDB = !!window.indexedDB;
    r.api.fetch = typeof fetch === "function";
    r.api.webSocket = typeof WebSocket === "function";
    r.api.audioContext = !!(window.AudioContext || window.webkitAudioContext);
    r.api.cores = navigator.hardwareConcurrency || 0;
    r.api.dpr = window.devicePixelRatio;
    r.api.viewport = window.innerWidth + "x" + window.innerHeight;
    r.origin = location.href.substring(0, 60);
    send("done", r);
});
]==]

function Web.Probe()
    local promise = open(page("<p>probe</p>", PROBE), { w = 320, h = 200 })
    return finish("web.probe", promise)
end

local OPEN = [==[ whenReady(function () { send("done", { via: window.__labVia, t: performance.now() }); }); ]==]

function Web.OpenTimes(count)
    count = count or 5
    local samples = {}
    local function one(i)
        if i > count then
            local ready, first = {}, {}
            for j, s in ipairs(samples) do ready[j], first[j] = s.ready, s.first end
            local data = {
                count = count,
                documentReadyMs = { median = PLib.Math.Median(ready), max = math.max(unpack(ready)) },
                firstMessageMs = { median = PLib.Math.Median(first), max = math.max(unpack(first)) },
                bridge = samples[1] and samples[1].via or "?",
                luaKbAfter = math.floor(collectgarbage("count")),
            }
            Bench.Report("web.open", data)
            return Async.Resolve(data)
        end
        local started = SysTime()
        local promise, panel = open(page("<p>open " .. i .. "</p>", OPEN), { w = 320, h = 200 })
        return promise:Then(function(result)
            samples[#samples + 1] = {
                ready = math.floor(((panel.ready or SysTime()) - started) * 1000),
                first = math.floor((SysTime() - started) * 1000),
                via = result.data and result.data.via,
            }
            if IsValid(panel) then panel:Remove() end
            return Async.Delay(0.3):Then(function() return one(i + 1) end)
        end)
    end
    return one(1)
end

local ANIMATED = [==[
whenReady(function () { send("ready", {}); });
]==]

local CSS_LIGHT = ".box{position:absolute;width:120px;height:120px;border-radius:16px;background:#3b82f6;animation:m 2s linear infinite}@keyframes m{from{transform:translate(0,0) rotate(0)}to{transform:translate(600px,300px) rotate(360deg)}}"
local CSS_STATIC = ".box{position:absolute;width:120px;height:120px;border-radius:16px;background:#3b82f6}"
local CSS_HEAVY = CSS_LIGHT ..".box{box-shadow:0 0 60px 20px rgba(59,130,246,.6)}.glass{position:absolute;inset:40px;backdrop-filter:blur(12px);background:rgba(255,255,255,.08)}"

local function frameCost(seconds)
    local p = Async.Promise()
    local total, frames = 0, 0
    local id = "PLib.Lab.FrameCost." .. math.floor(SysTime() * 1000)
    hook.Add("Think", id, function()
        total = total + FrameTime()
        frames = frames + 1
    end)
    timer.Simple(seconds, function()
        hook.Remove("Think", id)
        p:Resolve({ ms = frames > 0 and PLib.Math.Round(total / frames * 1000, 3) or 0, frames = frames })
    end)
    return p
end

function Web.FrameCost()
    local boxes = string.rep("<div class=\"box\"></div>", 6)
    local results = {}
    local function scenario(name, css, glass, w, h)
        local body = boxes .. (glass and "<div class=\"glass\"></div>" or "")
        local promise, panel = open(page(body, ANIMATED, { css = css }), { w = w or ScrW(), h = h or ScrH(), handlers = { ready = function() end }, timeout = false })
        return Async.Delay(1.5):Then(function() return frameCost(3) end):Then(function(cost)
            results[name] = cost
            if IsValid(panel) then panel:Remove() end
            promise:Reject("closed")
            return Async.Delay(0.5)
        end)
    end
    return frameCost(3):Then(function(base)
        results.baseline = base
        return scenario("fullscreenLight", CSS_LIGHT, false)
    end):Then(function()
        return scenario("fullscreenHeavy", CSS_HEAVY, true)
    end):Then(function()
        return scenario("fullscreenStatic", CSS_STATIC, false)
    end):Then(function()
        return scenario("window960Animated", CSS_LIGHT, false, 960, 540)
    end):Then(function()
        return scenario("window480Animated", CSS_LIGHT, false, 480, 270)
    end):Then(function()
        results.screen = ScrW() .. "x" .. ScrH()
        Bench.Report("web.frame", results)
        return results
    end)
end

local BRIDGE_TEST = [==[
var pongs = 0;
window.rt = function (i) { lab.pong(i); };
window.count = 0;
window.receive = function (s) { send("received", { length: s.length }); };
whenReady(function () {
    var t0 = performance.now();
    for (var i = 0; i < 2000; i++) { lab.ping(i); }
    var t1 = performance.now();
    var big = new Array(64 * 1024 + 1).join("x");
    lab.big(big);
    var ret = "none";
    try { lab.ret(function (v) { ret = "callback:" + v; }); } catch (e) { ret = "error"; }
    setTimeout(function () { send("phase1", { jsLoopMs: t1 - t0, ret: ret }); }, 500);
});
window.flush = function () { send("count", { count: window.count }); };
]==]

function Web.Bridge()
    local stats = { pings = 0 }
    local result = {}
    local p = Async.Promise()
    local panel
    local roundTrips, pending = {}, {}
    local functions = {
        ping = function()
            stats.pings = stats.pings + 1
            if stats.pings == 1 then stats.firstPing = SysTime() end
            stats.lastPing = SysTime()
        end,
        big = function(s) result.jsToLuaBytes = type(s) == "string" and #s or -1 end,
        ret = function() return 42 end,
        pong = function(i)
            local started = pending[i]
            if started then roundTrips[#roundTrips + 1] = (SysTime() - started) * 1000 end
            pending[i] = nil
        end,
    }
    local handlers = {}
    function handlers.phase1(data)
        result.jsLoopMs = data.jsLoopMs
        result.returnValue = data.ret
        result.pingsReceived = stats.pings
        result.pingSpanMs = stats.firstPing and PLib.Math.Round((stats.lastPing - stats.firstPing) * 1000, 2) or -1
        local i = 0
        local function nextTrip()
            i = i + 1
            if i > 50 then
                result.roundTripMs = { median = PLib.Math.Round(PLib.Math.Median(roundTrips), 2), p90 = PLib.Math.Round(PLib.Math.Percentile(roundTrips, 0.9), 2), samples = #roundTrips }
                local started = SysTime()
                for _ = 1, 500 do panel:RunJavascript("window.count++;") end
                result.luaToJsQueueMs = PLib.Math.Round((SysTime() - started) * 1000, 2)
                panel:RunJavascript("window.flush();")
                return
            end
            pending[i] = SysTime()
            panel:RunJavascript("rt(" .. i .. ");")
            timer.Simple(0.03, nextTrip)
        end
        nextTrip()
    end
    function handlers.count(data)
        result.luaToJsCalls = data.count
        local big = string.rep("y", 64 * 1024)
        result.luaToJsSent = #big
        panel:RunJavascript("receive(" .. Serialize.ToJS(big) .. ");")
    end
    function handlers.received(data)
        result.luaToJsBytes = data.length
        Bench.Report("web.bridge", result)
        if IsValid(panel) then panel:Remove() end
        p:Resolve(result)
    end
    local _, created = open(page("<p>bridge</p>", BRIDGE_TEST), { w = 320, h = 200, functions = functions, handlers = handlers, timeout = 30 })
    panel = created
    timer.Simple(35, function()
        if p:IsPending() then
            result.error = "timeout"
            Bench.Report("web.bridge", result)
            if IsValid(panel) then panel:Remove() end
            p:Reject("timeout")
        end
    end)
    return p
end

local ASSETS = [==[
var results = {}, violations = [];
document.addEventListener("securitypolicyviolation", function (e) { violations.push(e.violatedDirective + " " + String(e.blockedURI).substring(0, 40)); });
function img(name, src) {
    return new Promise(function (resolve) {
        var i = new Image();
        var t = setTimeout(function () { results[name] = "timeout"; resolve(); }, 4000);
        i.onload = function () { clearTimeout(t); results[name] = "ok " + i.naturalWidth + "x" + i.naturalHeight; resolve(); };
        i.onerror = function () { clearTimeout(t); results[name] = "error"; resolve(); };
        i.src = src;
    });
}
function font(name, url) {
    return new Promise(function (resolve) {
        try {
            var f = new FontFace(name, "url(" + url + ")");
            f.load().then(function () { results["font_" + name] = "ok"; resolve(); }, function (e) { results["font_" + name] = "error " + e; resolve(); });
        } catch (e) { results["font_" + name] = "unsupported " + e; resolve(); }
    });
}
whenReady(function () {
    Promise.all([
        img("silkicon", "asset://garrysmod/materials/icon16/user.png"),
        img("dataPng", "asset://garrysmod/data/p_lib_lab/probe.png"),
        img("labContent", "asset://garrysmod/materials/p_lib_lab/probe.png"),
        img("dataUrl", "data:image/png;base64,__PNG__"),
        img("remoteHttps", "https://p-lib-csp-probe.invalid/x.png"),
        font("LabFont", "asset://garrysmod/resource/fonts/p_lib_lab_probe.ttf"),
        font("SairaVigil", "asset://garrysmod/resource/fonts/sairasemicondensed-regular.ttf")
    ]).then(function () {
        var fetchResult = "none";
        try {
            fetch("asset://garrysmod/materials/icon16/user.png").then(function (r) { fetchResult = "ok " + r.status; }, function (e) { fetchResult = "blocked " + e; });
        } catch (e) { fetchResult = "throws " + e; }
        var remote = "none";
        try { fetch("https://p-lib-csp-probe.invalid/x").then(function () { remote = "ok"; }, function (e) { remote = "blocked " + e; }); } catch (e) { remote = "throws " + e; }
        setTimeout(function () { results.fetchAsset = fetchResult; results.fetchRemote = remote; results.violations = violations; results.origin = location.href.substring(0, 40); send("done", results); }, 1500);
    });
});
]==]

function Web.Assets()
    file.CreateDir("p_lib_lab")
    file.Write("p_lib_lab/probe.png", util.Base64Decode(PNG_1x1))
    local script = string.gsub(ASSETS, "__PNG__", PNG_1x1)
    local strict = "default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src 'none'; connect-src 'none'; font-src 'none'"
    local results = {}
    return open(page("<p>assets</p>", script), { w = 320, h = 200 }):Then(function(open1)
        results.open = open1.data
        if IsValid(open1.panel) then open1.panel:Remove() end
        return open(page("<p>assets csp</p>", script, { csp = strict }), { w = 320, h = 200 })
    end):Then(function(open2)
        results.strictCsp = open2.data
        if IsValid(open2.panel) then open2.panel:Remove() end
        Bench.Report("web.assets", results)
        return results
    end, function(err)
        results.error = tostring(err)
        Bench.Report("web.assets", results)
        error(err, 0)
    end)
end

local INPUT = [==[
var keys = [];
document.addEventListener("keydown", function (e) { if (keys.length < 80) { keys.push(e.key + "|" + e.code + "|" + e.keyCode); } });
whenReady(function () {
    var input = document.getElementById("t");
    input.focus();
    input.addEventListener("keydown", function (e) {
        if (e.key === "Enter") {
            var cps = [];
            for (var i = 0; i < input.value.length; i++) { cps.push(input.value.charCodeAt(i)); }
            send("done", { value: input.value, codes: cps, keys: keys });
        }
    });
});
]==]

function Web.Input()
    local frame = vgui.Create("DFrame")
    frame:SetTitle("p_lib Lab: type the line below in BOTH fields, then press Enter in the web field")
    frame:SetSize(760, 300)
    frame:Center()
    frame:MakePopup()
    local hint = vgui.Create("DLabel", frame)
    hint:SetText("àéèçù @ € # ~ { [ | ` \\ ^ ] } ² & ÀÉ œ")
    hint:SetFont("DermaLarge")
    hint:Dock(TOP)
    hint:SetTall(40)
    local native = vgui.Create("DTextEntry", frame)
    native:Dock(TOP)
    native:SetTall(30)
    native:SetPlaceholderText("native DTextEntry")
    local body = "<div style='padding:10px'><input id='t' style='width:95%;font-size:18px' placeholder='web input (press Enter)'></div>"
    local promise, panel = open(page(body, INPUT), { parent = frame, w = 740, h = 120, x = 10, y = 130, timeout = 300 })
    return promise:Then(function(result)
        result.data.native = native:GetValue()
        Bench.Report("web.input", result.data)
        if IsValid(frame) then frame:Remove() end
        return result.data
    end, function(err)
        if IsValid(frame) then frame:Remove() end
        error(err, 0)
    end)
end

local PORTAL = [==[
var rows = "";
for (var i = 1; i <= 40; i++) { rows += "<div class='row'><div class='slot' id='p" + i + "'></div><span>Row " + i + "</span></div>"; }
document.getElementById("list").innerHTML = rows;
var pending = false, updates = 0;
function report() {
    pending = false;
    var list = document.getElementById("list").getBoundingClientRect();
    var out = [];
    for (var i = 1; i <= 40; i++) {
        var r = document.getElementById("p" + i).getBoundingClientRect();
        if (r.bottom > list.top && r.top < list.bottom) { out.push([i, Math.round(r.left), Math.round(r.top), Math.round(r.width), Math.round(r.height)]); }
    }
    updates++;
    lab.rects(JSON.stringify({ list: [Math.round(list.top), Math.round(list.bottom)], slots: out }));
}
function schedule() { if (!pending) { pending = true; requestAnimationFrame(report); } }
whenReady(function () {
    document.getElementById("list").addEventListener("scroll", schedule);
    window.addEventListener("resize", schedule);
    schedule();
    setTimeout(function () { send("done", { updates: updates }); }, 20000);
});
]==]

function Web.Portal()
    local frame = vgui.Create("DFrame")
    frame:SetTitle("p_lib Lab: scroll the list, native avatars must follow the rows (closes in 20 s)")
    frame:SetSize(420, 520)
    frame:Center()
    frame:MakePopup()
    local avatars = {}
    local html
    local body = "<div id='list' style='position:absolute;top:0;left:0;right:0;bottom:0;overflow-y:scroll'></div>"
    local css = ".row{display:flex;align-items:center;gap:12px;height:48px;padding:0 12px;border-bottom:1px solid #2a3a50}.slot{width:32px;height:32px;border-radius:6px;background:#2a3a50}"
    local functions = {
        rects = function(text)
            local data = Serialize.DecodeJSON(text, { maxBytes = 16384 })
            if not data or not IsValid(html) then return end
            local seen = {}
            for _, slot in ipairs(data.slots or {}) do
                local id = slot[1]
                seen[id] = true
                local avatar = avatars[id]
                if not IsValid(avatar) then
                    avatar = vgui.Create("AvatarImage", html)
                    avatar:SetPlayer(LocalPlayer(), 32)
                    avatars[id] = avatar
                end
                avatar:SetPos(slot[2], slot[3])
                avatar:SetSize(slot[4], slot[5])
                avatar:SetVisible(slot[3] >= data.list[1] and slot[3] + slot[5] <= data.list[2])
            end
            for id, avatar in pairs(avatars) do
                if not seen[id] and IsValid(avatar) then avatar:SetVisible(false) end
            end
        end,
    }
    local promise, panel = open(page(body, PORTAL, { css = css }), { parent = frame, w = 400, h = 480, x = 10, y = 30, functions = functions, timeout = 40 })
    html = panel
    return promise:Then(function(result)
        result.data.avatars = table.Count(avatars)
        Bench.Report("web.portal", result.data)
        if IsValid(frame) then frame:Remove() end
        return result.data
    end, function(err)
        if IsValid(frame) then frame:Remove() end
        error(err, 0)
    end)
end

function Web.All()
    return Web.Probe():Then(function() return Web.Assets() end, function() return Web.Assets() end)
        :Then(function() return Web.Bridge() end, function() return Web.Bridge() end)
        :Then(function() return Web.OpenTimes(5) end, function() return Web.OpenTimes(5) end)
        :Then(function() return Web.FrameCost() end, function() return Web.FrameCost() end)
        :Then(function() Bench.Report("web.all", { done = true }) end, function(err) Bench.Report("web.all", { done = true, error = tostring(err) }) end)
end

local COMMANDS = {
    bench_web_probe = Web.Probe,
    bench_web_open = function() return Web.OpenTimes(5) end,
    bench_web_frame = Web.FrameCost,
    bench_web_bridge = Web.Bridge,
    bench_web_assets = Web.Assets,
    bench_web_input = Web.Input,
    bench_web_portal = Web.Portal,
    bench_web_all = Web.All,
}

for name, fn in pairs(COMMANDS) do
    A.Commands.Add(name, {
        realm = "client",
        privilege = "run",
        help = "commands.bench",
        run = function()
            local ok, err = pcall(fn)
            if not ok then Bench.Report(name, { error = tostring(err) }) end
        end,
    })
end
