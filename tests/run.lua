-- Offline tests in the Garry's Mod simulator.
-- p_lib itself:  luajit tests/run.lua [filter]
-- Your addon:    luajit ../p_lib/tests/run.lua --addon . [filter]   (from your addon's folder, specs in tests/spec/)
local ROOT = (arg[0] or ""):match("^(.-)[/\\]?tests[/\\]run%.lua$") or ""
local PREFIX = ROOT ~= "" and (ROOT .. "/") or ""
package.path = PREFIX .. "tests/?.lua;" .. PREFIX .. "tools/lib/?.lua;" .. package.path

local fs = require("fs")

local COLOR = os.getenv("NO_COLOR") == nil
local function paint(code, text)
    if not COLOR then return text end
    return "\27[" .. code .. "m" .. text .. "\27[0m"
end

local root = { name = nil, children = {}, tests = {}, before = {}, after = {} }
local current = root

function describe(name, fn)
    local suite = { name = name, parent = current, children = {}, tests = {}, before = {}, after = {} }
    current.children[#current.children + 1] = suite
    current = suite
    fn()
    current = suite.parent
end

function it(name, fn)
    current.tests[#current.tests + 1] = { name = name, fn = fn }
end

function before_each(fn) current.before[#current.before + 1] = fn end
function after_each(fn) current.after[#current.after + 1] = fn end

local function deepEqual(a, b, seen)
    if a == b then return true end
    if type(a) ~= "table" or type(b) ~= "table" then return false end
    seen = seen or {}
    if seen[a] == b then return true end
    seen[a] = b
    for k, v in pairs(a) do
        if not deepEqual(v, b[k], seen) then return false end
    end
    for k in pairs(b) do
        if a[k] == nil then return false end
    end
    return true
end

local function show(v)
    if type(v) == "string" then return string.format("%q", v) end
    if type(v) ~= "table" then return tostring(v) end
    local ok, json = pcall(require("json").encode, v)
    return ok and json or tostring(v)
end

local Expect = {}
Expect.__index = Expect

local function check(self, ok, message)
    if self.negate then ok = not ok end
    if not ok then error((self.negate and "expected not: " or "expected: ") .. message, 3) end
    return self
end

function Expect:toBe(v) return check(self, self.value == v, show(self.value) .. " to be " .. show(v)) end
function Expect:toEqual(v) return check(self, deepEqual(self.value, v), show(self.value) .. " to equal " .. show(v)) end
function Expect:toBeTruthy() return check(self, self.value and true or false, show(self.value) .. " to be truthy") end
function Expect:toBeFalsy() return check(self, not self.value, show(self.value) .. " to be falsy") end
function Expect:toBeNil() return check(self, self.value == nil, show(self.value) .. " to be nil") end
function Expect:toHaveLength(n) return check(self, #self.value == n, "length " .. #self.value .. " to be " .. n) end

function Expect:toContain(needle)
    local found = false
    if type(self.value) == "string" then
        found = self.value:find(needle, 1, true) ~= nil
    elseif type(self.value) == "table" then
        for _, v in pairs(self.value) do
            if deepEqual(v, needle) then
                found = true
                break
            end
        end
    end
    return check(self, found, show(self.value) .. " to contain " .. show(needle))
end

function Expect:toThrow(pattern)
    local ok, err = pcall(self.value)
    local matched = not ok and (not pattern or tostring(err):find(pattern, 1, true) ~= nil)
    return check(self, matched, "function to throw" .. (pattern and (" " .. show(pattern)) or "") .. (ok and "" or (", got " .. tostring(err))))
end

function expect(value)
    local e = setmetatable({ value = value }, Expect)
    e.never = setmetatable({ value = value, negate = true }, Expect)
    return e
end

local filter
local addons = {}
do
    local i = 1
    while arg[i] do
        if arg[i] == "--addon" and arg[i + 1] then
            addons[#addons + 1] = arg[i + 1] == "." and "" or (arg[i + 1]:gsub("[/\\]$", "") .. "/")
            i = i + 2
        else
            filter = arg[i]
            i = i + 1
        end
    end
end

-- Read by mocks.world: where p_lib lives and which addons are tested.
PLIB_TEST = { prefix = PREFIX, addons = addons }

local files = {}
local specDirs = {}
if #addons == 0 then specDirs[1] = PREFIX .. "tests/spec" end
for _, addon in ipairs(addons) do specDirs[#specDirs + 1] = addon .. "tests/spec" end
for _, dir in ipairs(specDirs) do
    for _, path in ipairs(fs.walk(dir)) do
        if path:match("_spec%.lua$") and (not filter or path:find(filter, 1, true)) then files[#files + 1] = path end
    end
end
table.sort(files)

for _, path in ipairs(files) do
    local chunk, err = loadfile(path)
    if not chunk then
        io.write(paint("31", "LOAD ERROR " .. err) .. "\n")
        os.exit(1)
    end
    describe(path:match("([^/]+)_spec%.lua$"), chunk)
end

local passed, failed, failures = 0, 0, {}
local started = os.clock()

local function chain(suite, field)
    local list = {}
    local node = suite
    local stack = {}
    while node do
        stack[#stack + 1] = node
        node = node.parent
    end
    for i = #stack, 1, -1 do
        for _, fn in ipairs(stack[i][field]) do list[#list + 1] = fn end
    end
    return list
end

local function run(suite, depth)
    if suite.name then io.write(string.rep("  ", depth - 1) .. paint("1", suite.name) .. "\n") end
    for _, test in ipairs(suite.tests) do
        local ok, err = true, nil
        for _, fn in ipairs(chain(suite, "before")) do
            ok, err = xpcall(fn, debug.traceback)
            if not ok then break end
        end
        if ok then ok, err = xpcall(test.fn, debug.traceback) end
        for _, fn in ipairs(chain(suite, "after")) do
            local okAfter, errAfter = xpcall(fn, debug.traceback)
            if ok and not okAfter then ok, err = false, errAfter end
        end
        local indent = string.rep("  ", depth)
        if ok then
            passed = passed + 1
            io.write(indent .. paint("32", "ok   ") .. test.name .. "\n")
        else
            failed = failed + 1
            io.write(indent .. paint("31", "FAIL ") .. test.name .. "\n")
            failures[#failures + 1] = { name = (suite.name or "") .. " > " .. test.name, err = err }
        end
    end
    for _, child in ipairs(suite.children) do run(child, depth + 1) end
end

run(root, 0)

for _, f in ipairs(failures) do
    io.write("\n" .. paint("31", f.name) .. "\n" .. tostring(f.err) .. "\n")
end

io.write(string.format("\n%s, %s (%.2fs)\n",
    paint(failed == 0 and "32" or "0", passed .. " passed"),
    paint(failed > 0 and "31" or "0", failed .. " failed"),
    os.clock() - started))
os.exit(failed == 0 and 0 or 1)
