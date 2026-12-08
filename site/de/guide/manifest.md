---
description: "Referenz des p_lib-Addon-Manifests für Garry's Mod: ID, Version, Abhängigkeiten und Semver-Bereiche, Module, Workshop-Inhalte, Dateien und Drop-in-Ordner."
---

# Manifest

Eine Datei pro Addon, `lua/p_lib_addons/<id>.lua`, die eine Tabelle zurückgibt.

```lua
return {
    id = "my_addon",
    name = "My addon",
    version = "1.2.0",
    prefix = "mad",
    command = "my_addon",
    requires = { p_lib = "^1.0", other_addon = "^2.0" },
    after = { "vigil?" },
    uses = { "ui", "web", "items" },
    content = { "self" },
    root = "my_addon/",
    files = { "sh_settings.lua", "sv_logic.lua", "cl_ui.lua", "web/*", "tests/*" },
    dropins = { "my_addon_ext/" },
}
```

| Feld | Pflicht | Bedeutung |
|---|---|---|
| `id` | ja | `[a-zA-Z][a-zA-Z0-9_]*`, höchstens 32 Zeichen, eindeutig; `p_lib` ist reserviert |
| `version` | ja | `x.y.z` |
| `root` | ja | Ordner unter `lua/`, endet auf `/` |
| `name` | | Anzeigename (Logs, Menü) ; standardmäßig die ID |
| `prefix` | | kurzes Präfix für Netzwerknachrichten, Convars und Tabellen ; standardmäßig die ID, höchstens 16 Zeichen |
| `command` | | Konsolenbefehl des Addons ; standardmäßig die ID |
| `requires` | | `{ p_lib = Bereich, other_id = Bereich }` ; das Addon wird übersprungen, wenn eine Abhängigkeit fehlt, fehlgeschlagen oder zu alt ist |
| `after` | | weiche Reihenfolge: nach diesen Addons laden, falls vorhanden (`?` markiert sie als optional) |
| `uses` | | optionale p_lib-Module und Packs (siehe [Grundbegriffe](./concepts#modules-and-packs)) |
| `content` | | an Spieler zu sendende Workshop-Objekte: IDs oder `"self"` für das eigene Objekt des Addons (automatisch gefunden) |
| `files` | | der Reihe nach zu ladende Dateien, relativ zu `root` ; `folder/*` lädt einen Ordner alphabetisch |
| `dropins` | | Ordner unter `lua/`, die andere Addons füllen dürfen, nach `files` geladen |

## Versionsbereiche

| Bereich | Akzeptiert |
|---|---|
| `^1.2` | ab 1.2.0, unter 2.0.0 (in 0.x: gleiche Minor-Version) |
| `~1.2.0` | 1.2.x |
| `>=1.2` | ab 1.2.0 |
| `1.2.3` | genau 1.2.3 |
| `*` | alles |

## Sprachdateien

Die Dateien `lua/<root>lang/<code>.lua` werden vor `files` in den Namespace des Addons geladen. Siehe [Übersetzungen](./i18n).

## Eine klare Meldung, wenn p_lib fehlt

Kopieren Sie das 10-zeilige Autorun des Labs nach `lua/autorun/<id>_check.lua`: Es gibt eine Meldung aus (und informiert Superadmins), wenn p_lib nicht installiert ist oder das Addon nicht laden wollte.

```lua
hook.Add("InitPostEntity", "my_addon.check", function()
    if PLib and PLib.Get and PLib.Get("my_addon") then return end
    local text = PLib and "My addon did not load: type p_lib status in the server console" or "My addon needs the p_lib addon"
    MsgC(Color(255, 90, 90), "[My addon] ", Color(255, 255, 255), text, "\n")
end)
```
