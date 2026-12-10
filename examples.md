---
url: https://patocheongit.github.io/p_lib/examples.md
description: >-
  Complete Garry's Mod addon examples built with p_lib: hello world, web shop
  with inventory, capture zone HUD, Discord logs, custom economy, interactive
  screen.
---

# Examples

Small complete addons, each showing one way to use p_lib. They follow the layout of [Your first addon](/guide/first-addon): a manifest in `lua/p_lib_addons/`, code in `lua/<id>/`, phrases in `lua/<id>/lang/`.

| Example | Shows |
|---|---|
| [Hello world](./hello) | the smallest addon: manifest, phrase, command |
| [Web shop with inventory](./shop) | items, economy capability, a validated request, a web app with its native fallback |
| [Zone with a HUD](./zone-hud) | zones, player state visible to the owner, a native HUD drawn only when needed |
| [Discord logs](./discord) | allowlisted HTTP from the server, a setting for the webhook, batched messages |
| [Custom economy](./economy) | your own capability provider, used by every p_lib addon |
| [Interactive screen](./screen) | an entity on the entity base with a web screen and a server counter |

The [p_lib Lab](https://github.com/PatocheOnGit/p_lib/tree/main/p_lib_lab) is the big example: every module, every component, every test.
