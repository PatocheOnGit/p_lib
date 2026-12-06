# Contributing

Thanks for your interest. p_lib is a personal library, so the scope stays focused, but bug reports, fixes and documentation improvements are welcome.

## Before you start

- For anything bigger than a small fix, open an issue or a discussion first.
- Read the [security rules](https://patocheongit.github.io/p_lib/guide/security): every network message is typed and bounded, the server decides, no `RunString`, `SendLua` or `net.ReadTable`.

## Checks

```
luajit tools/check.lua      static check: syntax, globals, banned APIs, line endings
luajit tests/run.lua        offline tests in the Garry's Mod simulator
node web/build.mjs --check  web bundles match their sources
```

Requirements: LuaJIT 2.1 and Node.js (`npm install` in `web/`, and in `site/` for the documentation).

## Style

- English for code, comments and documentation; every phrase shown to players goes through the language files (`lang/en.lua` and the other languages).
- Few comments, only to explain what the code cannot.
- Every visible feature gets a demo or a test in `p_lib_lab`.
