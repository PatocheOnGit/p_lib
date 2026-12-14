---@meta p_lib

---p_lib, the shared library for Garry's Mod addons. https://patocheongit.github.io/p_lib/
---@class PLib
---@field VERSION string Version of p_lib, e.g. "1.2.3"
---@field Ready boolean True once every addon is loaded (and, on the server, settings are loaded)
---@field Build string "dev" for a development copy, the build id of a release
---@field Console table Stands for the server console in permission checks and command contexts
---@field LoadedModules table<string, boolean> Optional modules loaded because an addon listed them in `uses`
---@field Log PLib.Logger Logs of p_lib itself
PLib = {}

PLib.NOTIFY_INFO = 0
PLib.NOTIFY_SUCCESS = 1
PLib.NOTIFY_ERROR = 2
PLib.NOTIFY_WARNING = 3

---@alias PLib.NotifyKind 0|1|2|3

---Context of an addon loaded by p_lib. Call it at the top of every file of the addon.
---```lua
---local A = PLib.Get("my_addon")
---```
---@param id string Addon id from its manifest
---@return PLib.AddonContext
function PLib.Get(id) end

---Translates a phrase of p_lib's own namespace.
---@param key string
---@param args? table Placeholders, `n` or `count` picks the plural form
---@param lang? string Language code, the player's language by default
---@return string
function PLib.L(key, args, lang) end

---Server: sends a translated notification. Client: shows one locally.
---@overload fun(ns: string, key: string, args?: table, kind?: PLib.NotifyKind)
---@param recipients Player|Player[]|table Players, or PLib.Console to print in the server console
---@param ns string Namespace of the phrase (addon id)
---@param key string Phrase key
---@param args? table
---@param kind? PLib.NotifyKind
function PLib.Notify(recipients, ns, key, args, kind) end

-- Addon context ---------------------------------------------------------------

---Everything an addon needs, already prefixed with its id or prefix.
---@class PLib.AddonContext
---@field id string Addon id
---@field name string Display name
---@field version string Addon version
---@field prefix string Short prefix for network messages, convars and tables
---@field root string Folder under lua/
---@field manifest PLib.Manifest The manifest as declared
---@field Log PLib.Logger Logs prefixed with the addon name
---@field Config PLib.ContextConfig Settings `<id>.<key>`
---@field Prefs PLib.ContextPrefs Player preferences `<prefix>_<key>` (client convars)
---@field Perm PLib.ContextPerm Privileges `<id>.<name>`
---@field Net PLib.ContextNet Network messages `<prefix>.<name>`
---@field Commands PLib.ContextCommands Console and chat commands
---@field Storage PLib.ContextStorage Server only: tables `<prefix>_<name>`
---@field Data PLib.ContextData Server only, `data` pack: key-value data
---@field Http PLib.ContextHttp Server only, `http` pack: outgoing requests, rate limited per addon
---@field Images PLib.ContextImages `http` pack: image hosts of the addon
---@field Items PLib.ContextItems `items` pack: item registration and inventories
local AddonContext = {}

---Translated phrase of the addon namespace.
---@param key string
---@param args? table Placeholders, `n` or `count` picks the plural form
---@param lang? string
---@return string
function AddonContext.L(key, args, lang) end

---Adds phrases at runtime.
---@param code string Language code
---@param phrases table
function AddonContext.Phrases(code, phrases) end

---Full key of a setting: `"<id>." .. key`.
---@param key string
---@return string
function AddonContext.Key(key) end

---Server: notification sent to players, translated on their side. Client: local notification.
---@overload fun(key: string, args?: table, kind?: PLib.NotifyKind)
---@param recipients Player|Player[]|table
---@param key string
---@param args? table
---@param kind? PLib.NotifyKind
function AddonContext.Notify(recipients, key, args, kind) end

---Server: called when a client loaded its Lua and received settings and privileges. Send initial data here.
---@param fn fun(ply: Player)
function AddonContext.OnPlayerReady(fn) end

---@class PLib.Logger
---@field name string
local Logger = {}
---@param fmt string
---@param ... any
function Logger.Debug(fmt, ...) end
---@param fmt string
---@param ... any
function Logger.Info(fmt, ...) end
---@param fmt string
---@param ... any
function Logger.Warn(fmt, ...) end
---@param fmt string
---@param ... any
function Logger.Error(fmt, ...) end

---@class PLib.ContextConfig
local ContextConfig = {}

---Declares a server setting, saved in the database and listed in the settings hub.
---```lua
---A.Config.Define("price", { type = "int", default = 50, min = 0, max = 1000, replicated = true })
---```
---@param key string Name without the addon id
---@param def PLib.ConfigDef
---@return PLib.ConfigDef
function ContextConfig.Define(key, def) end

---Current value: saved value, then override, then default.
---@param key string
---@return any
function ContextConfig.Get(key) end

---@param key string
---@return boolean
function ContextConfig.IsDefault(key) end

---@param key string
---@return any
function ContextConfig.Default(key) end

---Value used when nothing is saved.
---@param key string
---@param value any
function ContextConfig.Override(key, value) end

---@param key string
---@param owner string|Panel|Entity Listener id; a removed panel or entity drops the listener
---@param fn fun(value: any, before: any)
function ContextConfig.OnChanged(key, owner, fn) end

---Server: saves, logs and broadcasts if replicated. Client: asks the server.
---@param key string
---@param value any
---@param actor? Player|table
---@return boolean ok
---@return string? reasonKey
function ContextConfig.Set(key, value, actor) end

---@param key string
---@param actor? Player|table
---@return boolean ok
function ContextConfig.Reset(key, actor) end

---Full keys of every setting of the addon.
---@return string[]
function ContextConfig.Keys() end

---@class PLib.ContextPrefs
local ContextPrefs = {}

---Declares a player preference (client convar `<prefix>_<key>`), listed under "My preferences".
---@param key string
---@param def PLib.PrefDef
---@return PLib.PrefDef
function ContextPrefs.Define(key, def) end

---@param key string
---@return any
function ContextPrefs.Get(key) end

---Client only.
---@param key string
---@param value any
---@return boolean
function ContextPrefs.Set(key, value) end

---Client only.
---@param key string
---@param owner string
---@param fn fun(value: any)
function ContextPrefs.OnChanged(key, owner, fn) end

---Convar name: `<prefix>_<key>`.
---@param key string
---@return string
function ContextPrefs.Name(key) end

---@class PLib.ContextPerm
local ContextPerm = {}

---Registers the privilege `<id>.<name>` (with CAMI when an admin mod is installed).
---@param name string
---@param minAccess "user"|"admin"|"superadmin" Default rank
---@param description? string
function ContextPerm.Register(name, minAccess, description) end

---Unknown answers mean no. On clients, only for LocalPlayer().
---@param ply Player|table
---@param name string
---@return boolean
function ContextPerm.Has(ply, name) end

---@param name string
---@return string
function ContextPerm.Name(name) end

---@class PLib.ContextNet
local ContextNet = {}

---Full message name: `<prefix>.<name>`.
---@param name string
---@return string
function ContextNet.Name(name) end

---Declares a typed and bounded message. Anything that does not match is dropped before your handler.
---```lua
---A.Net.Register("buy", { dir = "toServer", privilege = "use", rate = { 3, 1 }, fields = { { "item", "str", 32 } } })
---```
---@param name string
---@param def PLib.NetDef
function ContextNet.Register(name, def) end

---Server handler: `fn(ply, data)`. Client handler: `fn(data)`.
---@param name string
---@param fn function
function ContextNet.Receive(name, fn) end

---Server: sends a declared message. Everyone when `recipients` is nil.
---@param name string
---@param data? table
---@param recipients? Player|Player[]|CRecipientFilter
function ContextNet.Send(name, data, recipients) end

---Client: sends a declared message to the server.
---@param name string
---@param data? table
function ContextNet.SendToServer(name, data) end

---Declares a request: the client asks, the server answers.
---@param name string
---@param def PLib.RequestDef
function ContextNet.RegisterRequest(name, def) end

---Server: answers a request. Return `true, reply` or `false, "phrase.key"`.
---@param name string
---@param fn fun(ply: Player, data: table): boolean, table|string|nil
function ContextNet.Answer(name, fn) end

---Client: sends a request. Errors: `denied`, `rate`, `timeout` or the key returned by the server.
---@param name string
---@param data? table
---@param callback? fun(ok: boolean, result: table|string)
---@param timeout? number Seconds, 10 by default
---@return integer requestId
function ContextNet.Request(name, data, callback, timeout) end

---Client: sends a request and returns a promise.
---@param name string
---@param data? table
---@param timeout? number
---@return PLib.Promise
function ContextNet.RequestAsync(name, data, timeout) end

---Declares a stream for payloads bigger than a net message (split, compressed, per-player quota).
---@param name string
---@param def PLib.StreamDef
function ContextNet.RegisterStream(name, def) end

---@param name string
---Server handler: `fn(ply, payload)`. Client handler: `fn(payload)`.
---@param fn function
function ContextNet.ReceiveStream(name, fn) end

---Server: streams a string or a table (sent as JSON) to players.
---@param name string
---@param payload string|table
---@param recipients? Player|Player[]
---@param onDone? fun()
function ContextNet.Stream(name, payload, recipients, onDone) end

---Client: streams a payload to the server.
---@param name string
---@param payload string|table
---@param onDone? fun()
function ContextNet.StreamToServer(name, payload, onDone) end

---@class PLib.ContextCommands
---@field Name string Console command of the addon (manifest `command`, the id by default)
local ContextCommands = {}

---Adds a subcommand: `<command> <sub> args...`.
---@param sub string
---@param spec PLib.CommandSpec
function ContextCommands.Add(sub, spec) end

---Makes `!word <sub> ...` in chat run the addon command.
---@param word string
function ContextCommands.ChatAlias(word) end

---@class PLib.ContextStorage
local ContextStorage = {}

---Full table name: `<prefix>_<name>`.
---@param name string
---@return string
function ContextStorage.Table(name) end

---Declares a table. p_lib creates it, adds missing columns and builds every query with parameters.
---@param name string
---@param def PLib.TableDef
function ContextStorage.Define(name, def) end

---@param name string
---@param row table
---@param cb? fun(id: integer?, err: string?)
function ContextStorage.Insert(name, row, cb) end

---@param name string
---@param row table
---@param keys string[] Columns that identify the row
---@param cb? fun(ok: boolean?, err: string?)
function ContextStorage.Upsert(name, row, keys, cb) end

---@param name string
---@param query? PLib.Query
---@param cb? fun(rows: table[]?, err: string?)
function ContextStorage.Select(name, query, cb) end

---@param name string
---@param where? table<string, any>
---@param cb? fun(row: table?, err: string?)
function ContextStorage.First(name, where, cb) end

---@param name string
---@param where? table<string, any>
---@param cb? fun(n: integer?, err: string?)
function ContextStorage.Count(name, where, cb) end

---Refused without a condition.
---@param name string
---@param where table<string, any>
---@param values table
---@param cb? fun(changed: integer?, err: string?)
function ContextStorage.Update(name, where, values, cb) end

---Refused without a condition.
---@param name string
---@param where table<string, any>
---@param cb? fun(deleted: integer?, err: string?)
function ContextStorage.Delete(name, where, cb) end

---Runs fn with the SQLite writes it makes grouped in one transaction (one disk sync instead of one per write).
---@param fn function
---@param ... any passed to fn
---@return boolean ok
---@return any ... what fn returned, or the error
function ContextStorage.Batch(fn, ...) end

---@class PLib.DataScope
local DataScope = {}
---@param key string
---@param default? any
---@return PLib.Promise
function DataScope.Get(key, default) end
---@param key string
---@param value any JSON-compatible, up to 64 KB
---@return PLib.Promise
function DataScope.Set(key, value) end
---@param key string
---@return PLib.Promise
function DataScope.Delete(key) end
---Operations on the same key run one after the other.
---@param key string
---@param fn fun(old: any): any
---@param default? any
---@return PLib.Promise
function DataScope.Update(key, fn, default) end
---@param key string
---@param amount? number
---@return PLib.Promise
function DataScope.Increment(key, amount) end
---@return PLib.Promise
function DataScope.All() end

---@class PLib.ContextData: PLib.DataScope
local ContextData = {}
---Values of one player.
---@param target Player|string Player or SteamID64
---@return PLib.DataScope
function ContextData.Player(target) end
---Path of a JSON file of the addon: `p_lib/addons/<id>/<name>.json`.
---@param name string
---@return string
function ContextData.File(name) end

---@class PLib.ContextHttp
local ContextHttp = {}
---@param opts PLib.HttpRequest
---@return PLib.Promise
function ContextHttp.Request(opts) end
---@param url string
---@param opts? PLib.HttpRequest
---@return PLib.Promise
function ContextHttp.Get(url, opts) end
---@param url string
---@param data table
---@param opts? PLib.HttpRequest
---@return PLib.Promise
function ContextHttp.PostJSON(url, data, opts) end
---@param webhook string Discord webhook URL
---@param message table|string
---@param opts? table
---@return PLib.Promise
function ContextHttp.Discord(webhook, message, opts) end
---@param response table
---@return table?
function ContextHttp.JSON(response) end

---@class PLib.ContextImages
local ContextImages = {}
---Declares the image hosts the addon needs (creates the `<id>.imageHosts` setting).
---@param defaults string[] e.g. { "cdn.example.org" }
function ContextImages.Hosts(defaults) end
---@return string[]
function ContextImages.AllowedHosts() end
---Client: downloads an image from an allowed host.
---@param url string
---@return PLib.Promise
function ContextImages.Get(url) end

---@class PLib.ContextItems
local ContextItems = {}
---@param name string
---@param def table
function ContextItems.Register(name, def) end
---@param name string
---@return table?
function ContextItems.Get(name) end
---@param name string
---@return string
function ContextItems.Id(name) end
---Server: opens (and loads) an inventory of the addon.
---@param name string
---@param opts? table
---@return PLib.Promise
function ContextItems.Open(name, opts) end
---@param ply Player
---@return PLib.Promise
function ContextItems.ForPlayer(ply) end
---@param ply Player
---@return table?
function ContextItems.Of(ply) end
---Client: the local player's inventory.
---@return table?
function ContextItems.Mine() end
---Client: asks the server to move, use or destroy a stack.
---@param action "move"|"use"|"destroy"
---@param slot integer
---@param to? integer
---@param count? integer
---@return PLib.Promise
function ContextItems.Action(action, slot, to, count) end

-- Definition tables -------------------------------------------------------------

---@alias PLib.SchemaType "bool"|"int"|"number"|"string"|"enum"|"list"|"map"|"struct"|"color"|"steamid"|"vector"

---A schema: validates settings, preferences, web messages, item data and stored values.
---@class PLib.SchemaDef
---@field type PLib.SchemaType
---@field default? any
---@field min? number int, number
---@field max? number int, number
---@field maxLength? integer string, vector
---@field minLength? integer string
---@field pattern? string string: Lua pattern
---@field raw? boolean string: skip control-character cleaning
---@field values? any[] enum
---@field of? PLib.SchemaDef list, map: item schema
---@field keys? PLib.SchemaDef map: key schema
---@field maxItems? integer list, map
---@field minItems? integer list
---@field unique? boolean list
---@field fields? table<string, PLib.SchemaDef> struct
---@field optional? boolean struct field

---@class PLib.ConfigDef: PLib.SchemaDef
---@field category? string Heading in the settings hub, "general" by default
---@field replicated? boolean Sent to every player; other settings only go to the players allowed to edit them
---@field secret? boolean Never logged nor sent to players (passwords, tokens, webhooks); cannot be replicated

---@alias PLib.PrefWidget "percent"|"key"|"language"|"theme"

---@class PLib.PrefDef: PLib.SchemaDef
---@field help? string Fallback label when there is no `prefs.<key>` phrase
---@field userinfo? boolean Lets the server read it with ply:GetInfoNum
---@field category? string
---@field widget? PLib.PrefWidget
---@field step? number Slider increment
---@field order? number Position in its group, lower first
---@field visible? fun(): boolean Shown only when it returns true
---@field hidden? boolean Never listed
---@field advanced? boolean Listed only with developer 1

---@alias PLib.Codec "u8"|"u16"|"u32"|"i8"|"i16"|"i32"|"bool"|"float"|"double"|"vec"|"ang"|"ent"|"player"|"color"|"str"|"steamid"|"data"|"list"|"json"

---A field: `{ name, codec }`, `{ name, codec, maxLength }` or `{ name, codec, { options } }`.
---Options: `min`, `max`, `pattern`, `raw`, `optional`, `of` (list item codec), `item` (list item options).
---@alias PLib.NetField [string, PLib.Codec, (integer|table)?]

---@class PLib.NetDef
---@field dir "toServer"|"toClient"
---@field fields? PLib.NetField[]
---@field rate? [number, number] Burst, then refill per second (toServer, { 5, 1 } by default)
---@field privilege? string Short privilege name, prefixed with the addon id ("@full.name" to use it as is)

---@class PLib.RequestDef
---@field fields? PLib.NetField[] Fields sent by the client
---@field reply? PLib.NetField[] Fields of the answer
---@field rate? [number, number]
---@field privilege? string
---@field timeout? number Seconds, 10 by default

---@class PLib.StreamDef
---@field dir "toServer"|"toClient"
---@field maxBytes integer Up to 64 MB
---@field privilege? string
---@field json? boolean Decode the payload as JSON before the handler
---@field rate? [number, number]
---@field timeout? number

---@alias PLib.ArgType "player"|"steamid"|"int"|"number"|"string"|"rest"|"duration"|"bool"|"enum"

---An argument: `{ name, type, optional = true, default = ..., min, max, values, unit }`.
---@alias PLib.CommandArg table

---@class PLib.CommandSpec
---@field run fun(ctx: PLib.CommandContext, args: table)
---@field args? PLib.CommandArg[]
---@field privilege? string
---@field help? string Phrase key of the help line
---@field chat? string[] Words that also run it from chat (!word, /word)
---@field realm? "server"|"client"|"shared" Where it runs, "server" by default
---@field usage? string

---@class PLib.CommandContext
---@field actor Player|table The player, or PLib.Console
---@field ns string
---@field command string
---@field sub string
---@field source "console"|"chat"
---@field args table
local CommandContext = {}
---Translated answer: a notification for players, a console line for the server.
---@param key string
---@param args? table
---@param kind? PLib.NotifyKind
function CommandContext:Reply(key, args, kind) end
---Raw console line for the actor.
---@param text string
function CommandContext:Print(text) end

---A column: `{ name, "integer"|"text"|"real", primary, auto, notNull, default, size, long }`.
---@alias PLib.Column table

---@class PLib.TableDef
---@field columns PLib.Column[]
---@field indexes? string[][]
---@field unique? string[][]
---@field shared? boolean Stored in the shared database (MySQL) when there is one

---@class PLib.Query
---@field where? table<string, any> A value means =, or { op, value } with = != < <= > >= in contains; ["$or"] = { {...}, {...} }
---@field order? [string, "asc"|"desc"]
---@field limit? integer Up to 1000
---@field offset? integer

---@class PLib.HttpRequest
---@field url? string HTTPS only, host in p_lib.httpHosts
---@field method? "GET"|"POST"|"PUT"|"PATCH"|"DELETE"|"HEAD"
---@field headers? table<string, string>
---@field body? string
---@field contentType? string

---The manifest returned by lua/p_lib_addons/<id>.lua.
---@class PLib.Manifest
---@field id string
---@field version string x.y.z
---@field root string Folder under lua/, ending with /
---@field name? string
---@field prefix? string
---@field command? string
---@field requires? table<string, string> e.g. { p_lib = "^1.2" }
---@field after? string[] Soft ordering, "id?" when optional
---@field uses? ("dev"|"ui"|"web"|"world"|"integrations"|"http"|"data"|"items"|"bases"|"screens")[]
---@field content? string[] Workshop ids, or "self"
---@field files? string[] Relative to root; "folder/*" loads a folder
---@field dropins? string[] Folders under lua/ other addons may fill

-- Promises ------------------------------------------------------------------------

---@class PLib.Promise
local Promise = {}
---@param onFulfilled? fun(value: any): any
---@param onRejected? fun(err: any): any
---@return PLib.Promise
function Promise:Then(onFulfilled, onRejected) end
---@param onRejected fun(err: any): any
---@return PLib.Promise
function Promise:Catch(onRejected) end
---@param fn fun()
---@return PLib.Promise
function Promise:Finally(fn) end
---@param value? any
function Promise:Resolve(value) end
---@param err? any
function Promise:Reject(err) end
---@return boolean
function Promise:IsPending() end
---@return boolean
function Promise:IsFulfilled() end
---@return boolean
function Promise:IsRejected() end
---@return any
function Promise:Value() end
