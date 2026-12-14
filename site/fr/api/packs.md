---
description: "API des packs de p_lib : intégrations et capacités, HTTP et images, données clé-valeur et fichiers JSON, objets et inventaires, bases d'armes et d'entités, écrans."
---

# Packs

## integrations

| API | |
|---|---|
| `PLib.Capability(name, subject, method)` | premier fournisseur présent qui accepte le sujet et possède la méthode |
| `PLib.Integrations.Add(id, { priority, detect, provides = { capability = methods } })` | adaptateur |
| `Integrations.Enabled(id)`, `IsActive(id)`, `Status()`, `Call(target, method, ...)` | |

Capacités : voir [Intégrations](/fr/guide/integrations#capabilities-and-adapters).

## http

| API | Realm | |
|---|---|---|
| `Http.Request({ url, method, headers, body, contentType, owner })` → promesse | sv | résout `{ code, body, headers, ms, host }` |
| `Http.Get(url, opts)`, `Http.PostJSON(url, data, opts)`, `Http.Discord(webhook, message, opts)` | sv | |
| `Http.JSON(response)` | sv | décodage borné |
| `A.Http.Request/Get/PostJSON/Discord/JSON` | sv | pareil, limité par addon |
| `Http.ParseURL(url)`, `HostMatches(host, pattern)`, `Allowed(url, list)`, `ImageKind(data)` | sh | |
| `Http.Backend()` → `fn, name` | sv | `reqwest`, `chttp` ou `gmod` (réglage `p_lib.httpBackend`) |
| `PLib.Images.Get(url, { hosts })` → promesse `{ material, path, asset }`, `Images.Clear()` | cl | `hosts` : hôtes autorisés en plus |
| `A.Images.Hosts(list)`, `A.Images.AllowedHosts()` | sh | hôtes d'images propres à l'addon (`<id>.imageHosts`, coupés par `p_lib.addonImageHosts`) |
| `A.Images.Get(url)` | cl | télécharge depuis les hôtes de p_lib ou de l'addon |

## data

| API | Realm | |
|---|---|---|
| `A.Data.Get(key, default)`, `Set(key, value)`, `Delete(key)`, `Update(key, fn, default)`, `Increment(key, n)`, `All()` | sv | promesses |
| `A.Data.Player(ply or steamid64)` | sv | mêmes méthodes, par joueur |
| `A.Data.File(name)` | sv | `p_lib/addons/<id>/<name>.json` |
| `PLib.Data.Get(ns, target, key, default)`... `ExportConfig(ns)`, `ImportConfig(ns, actor)`, `Forget(owner)` | sv | |
| `PLib.Files.WriteJSON(path, table, pretty)` → `ok, err` | sh | atomique avec sauvegarde |
| `PLib.Files.ReadJSON(path, default)` → `value, source` | sh | `main`, `backup`, `missing` |
| `PLib.Files.Delete(path)`, `Valid(path)` | sh | |

## items

| API | Realm | |
|---|---|---|
| `A.Items.Register(name, def)`, `A.Items.Id(name)`, `A.Items.Get(name)` | sh | def : `name icon model stack weight data Use usable noDestroy` |
| `Items.Get(id)`, `Items.Name(id, args)` | sh | |
| `Items.Inventory({ key, slots, maxWeight })` | sh | `Add(id, count, data)` → `added, "full"` ; `Remove(id, count)` ; `RemoveAt(slot, count)` ; `Move(from, to, count)` ; `Room(id, data)` ; `Count Has Weight FreeSlots List Serialize Load` |
| `Items.Open(key, opts)` → promesse, `Items.Close(key, save)`, `Items.Save(inv, cb)` | sv | |
| `Items.ForPlayer(ply)` → promesse, `Items.Of(ply)`, `Items.PlayerKey(ply)`, `EnablePlayerInventories()` | sv | |
| `Items.Watch(inv, ply)`, `Unwatch`, `Sync(inv)` | sv | |
| `A.Items.Open(name, opts)` | sv | inventaire sauvegardé sous `<id>:<name>` |
| `Items.Mine()`, `Items.Action(action, slot, to, count)` → promesse, `Items.Describe(inv)` | cl | |

Hooks : `PLib.Items.Changed(inv)` (sv), `PLib.Items.CanUse(ply, inv, slot, stack)`, `PLib.Items.CanDestroy(ply, inv, slot, stack)` (sv, renvoyer `false` pour bloquer), `PLib.Items.Synced(inv)` (cl).

## bases

`PLib.Bases.Weapon(class, def)`, `PLib.Bases.Entity(class, def)`, `PLib.Bases.Relocalize()`.

| Champ / méthode d'arme | |
|---|---|
| `PLibName` | clé de phrase du PrintName |
| `PLibVars = { { "Int", "Mode" } }` | NetworkVars |
| `PLibPrimary(self)`, `PLibSecondary(self)`, `PLibCooldown` | actions avec délai prédit |
| `PLibRange` | portée de trace par défaut |
| `self:PLibAction(seconds)` | délai prédit, `true` quand c'est permis |
| `self:PLibTrace(range, mask)` | trace compensée en lag |
| `self:PLibFirstTime(fn, ...)` | une fois par prédiction (sons, effets) |
| `self:PLibNotify(ns, key, args, kind)` | notifie le propriétaire (serveur) |

| Champ / méthode d'entité | |
|---|---|
| `PLibName`, `PLibModel`, `PLibVars` | |
| `PLibUse(self, ply)`, `PLibUseDistance`, `PLibUseCooldown` | serveur |
| `PLibInit(self)`, `PLibRemove(self)` | les deux côtés |
| `PLibDrawInfo(self)`, `PLibDrawDistance` | client |
| `PLibScreen` | spec d'écran, ou une fonction qui la renvoie |
| `self:PLibOwner()` | |

## screens

`PLib.Screens.Attach(ent, { app, w, h, scale, pos, ang, reach, handlers, state, namespaces, onReady(view, ent) })`, `Detach(ent)`, `Count()`, `Live()` (client). Réglages `p_lib.screensDistance`, `p_lib.screensFps`, `p_lib.screensMax`, `p_lib.screensUnload`, préférence `p_lib_screens_disable`.
