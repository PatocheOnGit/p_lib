---
description: "Le plus petit addon Garry's Mod sur p_lib : un manifeste, une phrase traduite et une commande console avec un argument joueur."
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
-- lua/hello/lang/fr.lua
return { greeting = "Bonjour {name} !", commands = { say = "Dire bonjour" } }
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

Tout le reste (lecture des arguments, joueurs inconnus, noms ambigus, aide traduite, limite de fréquence de la commande console) est géré par p_lib.
