---
url: https://patocheongit.github.io/p_lib/api/packs.md
description: >-
  p_lib packs API: integrations and capabilities, HTTP and images, key-value
  data and JSON files, items and inventories, weapon and entity bases, screens.
---

# Packs

## integrations

| API | |
|---|---|
| `PLib.Capability(name, subject, method)` | first present provider accepting the subject and having the method |
| `PLib.Integrations.Add(id, { priority, detect, provides = { capability = methods } })` | adapter |
| `Integrations.Enabled(id)`, `IsActive(id)`, `Status()`, `Call(target, method, ...)` | |

Capabilities: see [Integrations](/guide/integrations#capabilities-and-adapters).

## http

| API | Realm | |
|---|---|---|
| `Http.Request({ url, method, headers, body, contentType, owner })` → promise | sv | resolves `{ code, body, headers, ms, host }` |
| `Http.Get(url, opts)`, `Http.PostJSON(url, data, opts)`, `Http.Discord(webhook, message, opts)` | sv | |
| `Http.JSON(response)` | sv | bounded decode |
| `A.Http.Request/Get/PostJSON/Discord/JSON` | sv | same, limited per addon |
| `Http.ParseURL(url)`, `HostMatches(host, pattern)`, `Allowed(url, list)`, `ImageKind(data)` | sh | |
| `Http.Backend()` → `fn, name` | sv | `reqwest`, `chttp` or `gmod` (setting `p_lib.httpBackend`) |
| `PLib.Images.Get(url, { hosts })` → promise `{ material, path, asset }`, `Images.Clear()` | cl | `hosts`: extra allowed hosts |
| `A.Images.Hosts(list)`, `A.Images.AllowedHosts()` | sh | the addon's own image hosts (`<id>.imageHosts`, off with `p_lib.addonImageHosts`) |
| `A.Images.Get(url)` | cl | download from p_lib's or the addon's hosts |

## data

| API | Realm | |
|---|---|---|
| `A.Data.Get(key, default)`, `Set(key, value)`, `Delete(key)`, `Update(key, fn, default)`, `Increment(key, n)`, `All()` | sv | promises |
| `A.Data.Player(ply or steamid64)` | sv | same methods, per player |
| `A.Data.File(name)` | sv | `p_lib/addons/<id>/<name>.json` |
| `PLib.Data.Get(ns, target, key, default)`... `ExportConfig(ns)`, `ImportConfig(ns, actor)`, `Forget(owner)` | sv | |
| `PLib.Files.WriteJSON(path, table, pretty)` → `ok, err` | sh | atomic with backup |
| `PLib.Files.ReadJSON(path, default)` → `value, source` | sh | `main`, `backup`, `missing` |
| `PLib.Files.Delete(path)`, `Valid(path)` | sh | |

## items

| API | Realm | |
|---|---|---|
| `A.Items.Register(name, def)`, `A.Items.Id(name)`, `A.Items.Get(name)` | sh | def: `name icon model stack weight data Use usable noDestroy` |
| `Items.Get(id)`, `Items.Name(id, args)` | sh | |
| `Items.Inventory({ key, slots, maxWeight })` | sh | `Add(id, count, data)` → `added, "full"` ; `Remove(id, count)` ; `RemoveAt(slot, count)` ; `Move(from, to, count)` ; `Room(id, data)` ; `Count Has Weight FreeSlots List Serialize Load` |
| `Items.Open(key, opts)` → promise, `Items.Close(key, save)`, `Items.Save(inv, cb)` | sv | |
| `Items.ForPlayer(ply)` → promise, `Items.Of(ply)`, `Items.PlayerKey(ply)`, `EnablePlayerInventories()` | sv | |
| `Items.Watch(inv, ply)`, `Unwatch`, `Sync(inv)` | sv | |
| `A.Items.Open(name, opts)` | sv | inventory saved under `<id>:<name>` |
| `Items.Mine()`, `Items.Action(action, slot, to, count)` → promise, `Items.Describe(inv)` | cl | |

Hooks: `PLib.Items.Changed(inv)` (sv), `PLib.Items.CanUse(ply, inv, slot, stack)`, `PLib.Items.CanDestroy(ply, inv, slot, stack)` (sv, return `false` to block), `PLib.Items.Synced(inv)` (cl).

## bases

`PLib.Bases.Weapon(class, def)`, `PLib.Bases.Entity(class, def)`, `PLib.Bases.Relocalize()`.

| Weapon field / method | |
|---|---|
| `PLibName` | phrase key of the PrintName |
| `PLibVars = { { "Int", "Mode" } }` | NetworkVars |
| `PLibPrimary(self)`, `PLibSecondary(self)`, `PLibCooldown` | actions with a predicted cooldown |
| `PLibRange` | default trace range |
| `self:PLibAction(seconds)` | predicted cooldown, `true` when allowed |
| `self:PLibTrace(range, mask)` | lag compensated trace |
| `self:PLibFirstTime(fn, ...)` | once per prediction (sounds, effects) |
| `self:PLibNotify(ns, key, args, kind)` | notify the owner (server) |

| Entity field / method | |
|---|---|
| `PLibName`, `PLibModel`, `PLibVars` | |
| `PLibUse(self, ply)`, `PLibUseDistance`, `PLibUseCooldown` | server |
| `PLibInit(self)`, `PLibRemove(self)` | both realms |
| `PLibDrawInfo(self)`, `PLibDrawDistance` | client |
| `PLibScreen` | screen spec, or a function returning it |
| `self:PLibOwner()` | |

## screens

`PLib.Screens.Attach(ent, { app, w, h, scale, pos, ang, reach, handlers, state, namespaces, onReady(view, ent) })`, `Detach(ent)`, `Count()`, `Live()` (client). Settings `p_lib.screensDistance`, `p_lib.screensFps`, `p_lib.screensMax`, `p_lib.screensUnload`, preference `p_lib_screens_disable`.
