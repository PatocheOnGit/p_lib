---
url: https://patocheongit.github.io/p_lib/guide/security.md
description: >-
  Security rules for Garry's Mod addons: server authority, net message
  validation, no RunString or ReadTable, targeted data, safe SQL, strict web
  pages.
---

# Security rules

p_lib applies these rules for you; follow them in your own code.

1. **The server decides.** Clients send intentions (buy this, use that). Your handler checks the facts again: money, distance, cooldown, ownership.
2. **Every client message has a schema.** Typed fields with limits, a rate limit, a privilege. Invalid messages are dropped before your handler and counted. Clients cannot send `json`.
3. **Never** `SendLua`, `BroadcastLua`, `RunString`/`CompileString` on received data, `net.ReadTable`/`ReadType` on the server, NW2 variables, `SetAllowLua(true)`.
4. **Send to the players who need it.** Player state has visibility rules; non-replicated settings never leave the server; inventories go to their owner only.
5. **Bounded everything.** Strings have a maximum length, lists a maximum size, streams a quota per player, queries a limit.
6. **Permissions fail closed.** An unknown or pending answer is a refusal.
7. **SQL only through the declarative API**: parameters everywhere, no string building.
8. **Web pages**: strict CSP, escaped text, one entry point, schema-checked handlers. The page is untrusted.
9. **No outgoing calls by default.** HTTP, image downloads and audio streams are off until the owner allows hosts; a player never chooses a URL. Addons may declare their own image hosts: `p_lib hosts` lists them and `p_lib.addonImageHosts` turns them off.
10. **Downloaded content is checked**: allowed host, size cap, real PNG or JPEG.

Text received from players is cleaned (`PLib.Util.Sanitize`): control characters, bidirectional overrides and zero-width characters are removed, invalid UTF-8 is refused.
