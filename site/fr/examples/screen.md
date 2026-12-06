---
description: "Exemple : une entité terminal Garry's Mod avec un écran web interactif et un compteur côté serveur, construite sur les bases et les écrans de p_lib."
---

# Écran interactif

Une entité terminal avec un écran web : les joueurs appuient sur un bouton avec E, le serveur tient le compte.

```lua
-- manifeste : uses = { "bases", "screens", "data" }, files = { "sh_terminal.lua", "web/*", "cl_terminal.lua" }
```

```lua
-- lua/terminal/sh_terminal.lua
local A = PLib.Get("terminal")

A.Net.RegisterRequest("press", { rate = { 5, 3 }, reply = { { "count", "u32" } } })

PLib.Bases.Entity("terminal_screen", {
    PLibName = "terminal.entity",
    Category = "Terminal",
    Spawnable = true,
    PLibModel = "models/props_lab/monitor01a.mdl",
    PLibScreen = function(self)
        return {
            app = "terminal.screen",
            w = 512, h = 320, scale = 0.1,
            pos = Vector(4, -25.6, 76), ang = Angle(0, 90, 90),
            namespaces = { "terminal" },
            handlers = { press = { fn = function() return A.Net.RequestAsync("press") end } },
        }
    end,
})

if SERVER then
    local count = 0
    A.Data.Get("count", 0):Then(function(n) count = n end)
    A.Net.Answer("press", function()
        count = count + 1
        A.Data.Set("count", count)
        return true, { count = count }
    end)
end
```

```lua
-- lua/terminal/cl_terminal.lua
PLib.Web.RegisterApp("terminal.screen", { namespaces = { "terminal" } })
```

```jsx
// terminal/web/screen/index.jsx
import { useState } from "preact/hooks";
import { mount, useT, request, Button, Stack, Text } from "@p_lib/web";

const T = useT("terminal");

function Screen() {
    const [count, setCount] = useState(null);
    return (
        <Stack gap={3} pad={5} align="center" justify="center" style={{ height: "100%" }}>
            <Button size="lg" icon="star" onClick={() => request("press").then((r) => setCount(r.count))}>{T("press")}</Button>
            {count !== null && <Text size="xl">{T("pressed", { n: count })}</Text>}
        </Stack>
    );
}

mount(Screen);
```

La page fait 512 × 320 pixels dessinés à 0,1 unité par pixel (51 × 32 unités), flottant au-dessus du moniteur, face à son avant. Visez le bouton et appuyez sur E.
