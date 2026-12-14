---
description: "Écrans web interactifs sur les entités Garry's Mod : une application Preact dessinée en 3D2D, utilisée avec le viseur et la touche utiliser, en pause quand elle est loin."
---

# Écrans sur les entités

Ajoutez `"screens"` à `uses` (il charge `web`). Un écran est une application web dessinée sur une entité : les joueurs la visent avec le viseur et appuient sur **E** pour cliquer.

```lua
PLib.Bases.Entity("my_terminal", {
    PLibModel = "models/props_lab/monitor01a.mdl",
    PLibScreen = function(self)
        return {
            app = "my_addon.terminal",
            w = 512, h = 320,                  -- taille de la page en pixels
            scale = 0.1,                       -- unités du monde par pixel
            pos = Vector(4, -25.6, 76),        -- coin haut gauche, relatif à l'entité
            ang = Angle(0, 90, 90),            -- tourné vers l'avant de l'entité
            reach = 120,                       -- distance d'interaction
            namespaces = { "my_addon" },
            handlers = { press = { fn = function() return A.Net.RequestAsync("press") end } },
            onReady = function(view, ent) view:Set("title", "Terminal") end,
        }
    end,
})
```

Ou attachez-en un vous-même côté client : `PLib.Screens.Attach(ent, spec)`, `PLib.Screens.Detach(ent)`.

- Le survol et les clics sont simulés dans la page : boutons, onglets et lignes reçoivent la classe `pl-hover`.
- Les écrans sont dessinés jusqu'à `p_lib.screensDistance` et rafraîchis au plus `p_lib.screensFps` fois par seconde ; les écrans lointains sont en pause.
- Un écran ne charge sa page que lorsqu'un joueur arrive à portée, au plus `p_lib.screensMax` à la fois, et la décharge après `p_lib.screensUnload` secondes hors de portée. `onReady` est rappelé à chaque chargement.
- Aucun hook ne tourne tant qu'il n'y a pas d'écran. Les joueurs peuvent masquer tous les écrans avec `p_lib_screens_disable`.
- Gardez la page immobile au repos : un écran ne redessine sa texture qu'à la fréquence configurée.
