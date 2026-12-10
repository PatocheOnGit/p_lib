---
url: https://patocheongit.github.io/p_lib/guide/release.md
description: >-
  Ship a Garry's Mod addon built on p_lib: checks, Workshop content, required
  items, unlisted items, versions and bundled release builds.
---

# Shipping an addon

## Before releasing

1. `luajit ../p_lib/tools/check.lua --root lua`: static check, then `luajit ../p_lib/tests/run.lua --addon .`: offline tests ([Testing](./testing)).
2. Your suites pass in game: `p_lib test my_addon all`.
3. Web bundles are up to date: `node web/build.mjs --check` (or rebuild them).
4. Every language file has the same keys as `en.lua`.

## Workshop

* Bump `version` in the manifest, keep `requires = { p_lib = "^1.0" }`.
* Assets of the addon (materials, fonts, sounds) go in its own item; `content = { "self" }` in the manifest makes the server send it to players.
* Workshop file paths must be lowercase.
* Mark p_lib as a **required item** of your Workshop item.
* Upload with gmpublisher or `gmad` + `gmpublish`. Items meant for one server can stay **Unlisted** (not Hidden: players could not download the content).

## Release builds

p_lib supports bundled releases: each original file becomes a function registered with `PLib.Packed.Add(addon, build, path, fn)` inside a few `lua/p_lib_packed/<addon>_sh_N.lua` / `_sv_N.lua` files (server files never go into a bundle sent to clients). The loader runs those functions instead of compiling one file at a time, which divides the load time by about 8. A development copy installed next to a release is reported.

## Versions

p_lib follows semantic versioning: `^1.0` accepts every 1.x release. Breaking changes only happen in a new major version.
