local A = PLib.Get("p_lib_lab")
local Suite = PLib.Test.Suite
local Web, Async, Serialize = PLib.Web, PLib.Async, PLib.Serialize

local SID = "76561198000000042"

local function last(view)
    return view.outbox[#view.outbox]
end

local function openView(t, opts)
    local ready = Async.Promise()
    opts = opts or {}
    opts.w, opts.h = opts.w or 320, opts.h or 200
    opts.onReady = function(v) ready:Resolve(v) end
    local view = Web.Open("p_lib_lab.lab", opts)
    local ok = pcall(t.Await, t, Async.Timeout(ready, 8, "timeout"))
    return view, ok
end

Suite("p_lib_lab", "web.bundles", { realm = "client" }, function(t)
    local runtime, hash = Web.Bundle("p_lib.runtime")
    t:Check("runtime bundle complete", type(runtime) == "string" and #runtime > 10000)
    t:Check("runtime hash", type(hash) == "string" and string.find(hash, "^%x+$") ~= nil)
    t:Check("runtime css", Web.HasBundle("p_lib.runtime@css"))
    t:Check("lab bundle", Web.HasBundle("p_lib_lab.lab") and Web.HasBundle("p_lib_lab.lab@css"))
    t:Check("lab app registered", Web.apps["p_lib_lab.lab"] ~= nil)
    Web.AddChunk("p_lib_lab.test", 2, 2, "h1", "world")
    t:Check("incomplete bundle hidden", Web.Bundle("p_lib_lab.test") == nil)
    Web.AddChunk("p_lib_lab.test", 1, 2, "h1", "hello ")
    t:Equal("chunks joined in order", Web.Bundle("p_lib_lab.test"), "hello world")
    Web.AddChunk("p_lib_lab.test", 1, 1, "h2", "new")
    t:Equal("new hash replaces the bundle", Web.Bundle("p_lib_lab.test"), "new")
    t:Throws("invalid bundle id", function() Web.AddChunk("../x", 1, 1, "h", "") end)
    t:Throws("invalid chunk index", function() Web.AddChunk("p_lib_lab.test", 3, 2, "h", "") end)
    Web.bundles["p_lib_lab.test"] = nil
end)

Suite("p_lib_lab", "web.page", { realm = "client" }, function(t)
    local csp = Web.CSP()
    t:Check("csp blocks by default", string.find(csp, "default-src 'none'", 1, true) ~= nil)
    t:Check("csp blocks network", string.find(csp, "connect-src 'none'", 1, true) ~= nil and string.find(csp, "frame-src 'none'", 1, true) ~= nil)
    t:Check("valid host", Web.ValidHost("i.imgur.com") and Web.ValidHost("*.steamstatic.com"))
    t:Check("invalid hosts", not Web.ValidHost("evil.com'; script-src *") and not Web.ValidHost("localhost") and not Web.ValidHost(("a"):rep(100) .. ".com"))
    Web.AddChunk("p_lib_lab.inject", 1, 1, "x", "var s = '</script><script>alert(1)</script>';")
    Web.RegisterApp("p_lib_lab.inject", {})
    local html = Web.Page(Web.apps["p_lib_lab.inject"])
    t:Check("bundle cannot close its script tag", string.find(html, "</script><script>alert", 1, true) == nil)
    t:Check("page has the CSP", string.find(html, "Content-Security-Policy", 1, true) ~= nil)
    t:Check("tokens present", string.find(Web.TokensCSS(), "--pl-primary:", 1, true) ~= nil)
    Web.bundles["p_lib_lab.inject"], Web.apps["p_lib_lab.inject"] = nil, nil
    local phrases = Web.PhrasesFor({ "p_lib_lab" })
    t:Check("phrases of the namespace", phrases["p_lib_lab.web.title"] ~= nil)
    t:Check("no phrase of other namespaces", phrases["p_lib.ui.close"] == nil)
end)

Suite("p_lib_lab", "web.view", { realm = "client" }, function(t)
    if not Web.Supported() then
        t:Log("web views unavailable here (%s)", select(2, Web.Supported()))
        return
    end
    local added
    local view, ready = openView(t, {
        handlers = {
            add = {
                schema = { type = "struct", fields = { a = { type = "int", min = 0, max = 100 }, b = { type = "int", min = 0, max = 100 } } },
                fn = function(_, d) added = d.a + d.b return added end,
            },
            later = { fn = function() return Async.Delay(0.1, 7) end },
            boom = { fn = function() error("on purpose") end },
        },
    })
    t:Check("view ready (runtime answered)", ready and view:IsReady() and view.mounted == true)
    if not ready then return view:Close() end
    view.ready = false

    view:Receive('{"t":"add","d":{"a":2,"b":3},"id":1}')
    local reply = last(view)
    t:Check("request answered", added == 5 and reply.op == "reply" and reply.id == 1 and reply.ok and reply.data == 5, reply)
    view:Receive('{"t":"add","d":{"a":"x","b":3},"id":2}')
    reply = last(view)
    t:Check("schema refusal", reply.id == 2 and reply.ok == false and reply.error == "invalid" and view.rejected == 1, reply)
    view:Receive('{"t":"add","d":{"a":1,"b":2,"admin":true},"id":3}')
    t:Check("unknown field refused", last(view).ok == false and view.rejected == 2)
    view:Receive('{"t":"boom","id":4}')
    t:Check("handler error answered", last(view).id == 4 and last(view).error == "failed")
    view:Receive('{"t":"later","id":5}')
    t:Wait(0.3)
    t:Check("promise reply", last(view).id == 5 and last(view).data == 7, last(view))

    local before = view.rejected
    view:Receive("not json")
    view:Receive('{"t":"nothere"}')
    view:Receive('{"t":"add","id":-4}')
    view:Receive('{"t":"add","id":1.5}')
    view:Receive(string.rep("a", 70000))
    view:Receive({})
    t:Equal("bad messages rejected", view.rejected - before, 6)

    view.outbox, view.sets = {}, {}
    view:Set("a", 1):Set("b", 2):Set("a", 3)
    t:Check("sets coalesced", #view.outbox == 2 and view.outbox[1].value == 3, view.outbox)
    view:Set("nested.path", { list = { 1, 2 } })
    t:Check("set ops encodable", Serialize.ToJS(view.outbox) ~= nil)
    t:Throws("invalid path", function() view:Set("a b", 1) end)

    view.ready = true
    local batches = view.sentBatches
    t:Wait(0.2)
    t:Check("outbox flushed in one batch", #view.outbox == 0 and view.sentBatches == batches + 1)

    Web.UpdatePortals(view, { items = {
        { k = "ok", kind = "avatar", sid = SID, x = 0, y = 0, w = 32, h = 32 },
        { k = "traversal", kind = "model", model = "models/../../cfg/x.mdl", x = 0, y = 0, w = 32, h = 32 },
        { k = "kind", kind = "evil", x = 0, y = 0, w = 32, h = 32 },
        { k = "nan", kind = "avatar", sid = SID, x = 0 / 0, y = 0, w = 32, h = 32 },
        { k = "badsid", kind = "avatar", sid = "123", x = 0, y = 0, w = 32, h = 32 },
    } })
    local keys = {}
    for key in pairs(view.portals) do keys[#keys + 1] = key end
    t:Equal("only valid portals created", keys, { "ok" })
    local avatar = view.portals.ok and view.portals.ok.panel
    Web.UpdatePortals(view, { items = {} })
    t:Check("portals removed", next(view.portals) == nil and not IsValid(avatar))

    local limited = Web.Open("p_lib_lab.lab", { w = 64, h = 64, burst = 3, rate = 1 })
    for _ = 1, 10 do limited:Receive('{"t":"nothere"}') end
    t:Check("rate limited", limited.rejected == 10 and limited.limiter.buckets[limited].tokens < 1)
    limited:Close()

    local panel = view.panel
    view:Close()
    t:Check("closed", Web.active[view] == nil and not IsValid(panel) and view.panel == nil)
    view:Receive('{"t":"add","d":{"a":1,"b":1},"id":9}')
    t:Check("closed view ignores the bridge", added == 5)
end)

Suite("p_lib_lab", "web.fallback", { realm = "client" }, function(t)
    local previous = PLib.Prefs.Get("p_lib_web_disable")
    PLib.Prefs.Set("p_lib_web_disable", true)
    local parent = vgui.Create("Panel")
    local built
    local view = Web.Open("p_lib_lab.lab", { parent = parent, fallback = function(p) built = vgui.Create("DLabel", p) return built end })
    PLib.Prefs.Set("p_lib_web_disable", previous)
    t:Check("fallback used", view.fallback == true and view.reason == "player" and view.panel == built and IsValid(built))
    t:Check("fallback phrase", PLib.L("web.reason.player") ~= "p_lib.web.reason.player")
    view:Close()
    t:Check("fallback closed", not IsValid(built))
    parent:Remove()
    local unknown = pcall(Web.Open, "p_lib_lab.nothere")
    t:Check("unknown app refused", not unknown)
end)

Suite("p_lib_lab", "web.navigation", { realm = "client" }, function(t)
    if not Web.Supported() then return end
    local view = Web.Open("p_lib_lab.lab", { w = 64, h = 64 })
    local panel = view.panel
    local stopped = 0
    local stop = panel.StopLoading
    panel.StopLoading = function(self) stopped = stopped + 1 end
    panel:OnBeginLoadingDocument("https://example.com/steal")
    panel:OnBeginLoadingDocument("asset://html/?abc")
    panel.StopLoading = stop
    t:Equal("remote navigation blocked", stopped, 1)
    view:Close()
end)

A.WebTests = true
