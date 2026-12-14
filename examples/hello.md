---
url: https://patocheongit.github.io/p_lib/examples/hello.md
description: >-
  The smallest Garry's Mod addon on p_lib: a manifest, a translated phrase and a
  console command with a player argument.
---

# Hello world

```lua
-- lua/p_lib_addons/hello.lua
return {
    id = "hello",
    version = "1.0.0",
    requires = { p_lib = "^1.0" },
    root = "hello/",
    files = { "sh_hello.lua" },
}
```

```lua
-- lua/hello/lang/en.lua
return { greeting = "Hello {name}!", commands = { say = "Say hello" } }
```

```lua
-- lua/hello/sh_hello.lua
local A = PLib.Get("hello")

A.Commands.Add("say", {
    help = "commands.say",
    args = { { "target", "player" } },
    run = function(ctx, args)
        A.Notify(args.target, "greeting", { name = args.target:Nick() }, PLib.NOTIFY_SUCCESS)
        ctx:Reply("greeting", { name = args.target:Nick() })
    end,
})
```

```
hello say Bob
hello help
```

Everything else (argument parsing, unknown players, ambiguous names, translated help, rate limit of the console command) is handled by p_lib.
