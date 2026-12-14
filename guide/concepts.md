---
url: https://patocheongit.github.io/p_lib/guide/concepts.md
description: >-
  How p_lib works in Garry's Mod: manifests instead of autorun, load order,
  realms from file prefixes, prefixed addon contexts, modules, packs and release
  builds.
---

# Core concepts

## p_lib loads the addons

Garry's Mod runs `lua/autorun/` files in an order you do not control, so an addon may run before the library it needs. p_lib removes the problem: an addon has **no loading autorun**, only a manifest in `lua/p_lib_addons/`. At startup p_lib:

1. loads its kernel and services;
2. reads every manifest, validates it, checks version ranges;
3. sorts the addons by dependency (`requires`, `after`); a cycle only disables the addons involved;
4. loads the optional modules at least one addon asked for in `uses`;
5. loads each addon: its language files, then its `files` in order, then the `dropins` folders other addons filled.

An addon that fails is isolated: the error is printed, its dependents are skipped, the others load normally. `p_lib status` shows the state of each addon and the reason of any failure; superadmins are told in game.

## Realms come from the file name

| Prefix | Runs on | Sent to clients |
|---|---|---|
| `sv_` | server | no |
| `cl_` | client | yes |
| `sh_` (or no prefix) | both | yes |

`tests/*` or `lang/*` in `files` loads a whole folder in alphabetical order.

## The context

`PLib.Get(id)` returns the addon's context. Everything in it is already prefixed:

| You write | It becomes |
|---|---|
| `A.Config.Define("price", ...)` | setting `my_addon.price` |
| `A.Net.Register("buy", ...)` | network message `mad.buy` (prefix `mad`) |
| `A.Prefs.Define("compact", ...)` | client convar `mad_compact` |
| `A.Storage.Define("orders", ...)` | table `mad_orders` |
| `A.Perm.Register("sell", ...)` | privilege `my_addon.sell` |
| `A.L("shop.title")` | phrase `my_addon.shop.title` in the player's language |

Two addons can never collide, and you never forget a prefix. See [The addon context](./context).

## Modules and packs

The kernel, services and toolkit are always loaded. The rest is loaded only if an addon lists it in `uses`:

| Name | Content |
|---|---|
| `dev` | test suites and benchmarks |
| `ui` | native interface kit |
| `web` | HTML interface kit |
| `world` | traces, zones, player state, input, clock, chat, audio, 3D2D, camera, effects |
| `integrations` | gamemode and addon adapters behind capabilities |
| `http` | outgoing requests (server) and image downloads (client) |
| `data` | key-value storage, safe JSON files, settings export |
| `items` | item registry and inventories |
| `bases` | weapon and entity bases |
| `screens` | web apps drawn on entities (loads `web`) |

## The server decides

Clients only send intentions. Every message from a client is decoded with a fixed schema, size-checked, rate limited and checked against a privilege before your handler runs; your handler still checks the facts (does the player have the money, is the entity close). Web pages follow the same rule: a button in a page sends a request, a Lua handler validates it, and the server decides. See [Security rules](./security).

## Release builds

A development copy keeps one file per module, which is easy to work with. A release build bundles the Lua of an addon into a few files: the server loads p_lib and the Lab in about 65 ms instead of 500 ms, because Garry's Mod pays a fixed cost for every file it sends and compiles. Installing a release and a development copy together is reported.
