---
description: "p_lib ist eine Open-Source-Lua-Bibliothek für Garry's-Mod-Addons (GMod): Lader, sicheres Netzwerk, Einstellungen, Übersetzungen, Speicher, Gameplay-Werkzeuge, native und HTML-Oberflächen-Kits."
---

# Was ist p_lib

p_lib ist eine Bibliothek für Garry's-Mod-Addons. Jedes Addon schreibt am Ende dieselbe Infrastruktur neu: Dateien in der richtigen Reihenfolge laden, Netzwerknachrichten, die Cheater nicht missbrauchen können, Einstellungen, die gespeichert und an Spieler gesendet werden, Übersetzungen, Rechte, eine Datenbankschicht, Konsolenbefehle. p_lib erledigt das einmal, getestet, und gibt jedem Addon einen fertigen **Kontext**, in dem alles schon mit dem Namen des Addons versehen ist.

Darauf aufbauend bietet es:

- einen **Werkzeugkasten** aus reinen Funktionen (Mathematik und Easings, Vektoren, Geometrie, Farben, Formate, Dauern, Datenstrukturen, Promises, unscharfe Suche, Zufall mit Seed, Fortschrittskurven), außerhalb des Spiels getestet;
- **Welt- und Gameplay-Werkzeuge**: Traces, räumliche Abfragen, Zonen, Zustand pro Spieler mit Sichtbarkeitsregeln, umbelegbare Tasten und Halten zum Interagieren, eine synchrone Uhr, 3D2D-Beschriftungen und Markierungen, Kamerafahrten, Effekte;
- ein **natives Oberflächen-Kit** (Derma) und ein **HTML-Oberflächen-Kit** (Preact auf dem Chromium von GMod), die ein Theme, eine Skalierung und einen Symbolsatz teilen;
- optionale **Packs**: Gegenstände und Inventare, Integrationen mit Gamemodes und Addons (DarkRP, Helix, Fahrzeuge, Admin-Mods), Waffen- und Entity-Basen, Web-Bildschirme auf Entities, ausgehendes HTTP.

## So funktioniert es, in einem Bild

```
your_addon/
├─ lua/p_lib_addons/your_addon.lua   Manifest: Dateien, Abhängigkeiten, genutzte Module
└─ lua/your_addon/                   Ihr Code, Realm über das Dateipräfix (sh_, sv_, cl_)
```

p_lib findet alle Manifeste, sortiert die Addons nach Abhängigkeiten, lädt nur die angeforderten Module und lädt dann jedes Addon mit einem Kontext:

```lua
local A = PLib.Get("your_addon")

A.Config.Define("price", { type = "int", default = 50, min = 0, max = 10000, replicated = true })
A.Net.Register("buy", { dir = "toServer", privilege = "use", rate = { 3, 1 }, fields = { { "item", "str", 32 } } })
A.Commands.Add("give", { privilege = "admin", args = { { "target", "player" } }, run = function(ctx, args) ... end })
print(A.L("shop.title"))
```

## Das Muster-Addon

Das Repository enthält **p_lib Lab**, ein Addon, das jeden Teil der Bibliothek nutzt, alle Testreihen im Spiel ausführt und jede Komponente zeigt. Im Zweifel schauen Sie nach, wie das Lab es macht: [`p_lib_lab/`](https://github.com/PatocheOnGit/p_lib/tree/main/p_lib_lab).

::: info Nicht dasselbe PLib
p_lib von PatocheOnGit hat nichts mit [PLib von Pika Software](https://github.com/Pika-Software/plib) zu tun, einer älteren Garry's-Mod-Bibliothek, die 2023 archiviert wurde.
:::

## Nächste Schritte

- Sie betreiben einen Server: [Installation](./install).
- Sie schreiben ein Addon: [Ihr erstes Addon](./first-addon), dann [Grundbegriffe](./concepts).
- Sie suchen eine Funktion: [API-Referenz](/api/).
