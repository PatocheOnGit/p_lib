---
description: "Schritt-für-Schritt-Anleitung: Ihr erstes Garry's-Mod-Addon mit p_lib, mit Manifest, Übersetzungen, einer Einstellung, einem Konsolenbefehl, einer Netzwerkanfrage und einem Fenster."
---

# Ihr erstes Addon

Wir bauen `greeter`: eine Einstellung, eine übersetzte Nachricht, einen Konsolenbefehl, eine Netzwerkanfrage und ein kleines Fenster. Etwa 60 Zeilen.

## 1. Dateien

```
greeter/
├─ addon.json
├─ lua/p_lib_addons/greeter.lua
└─ lua/greeter/
   ├─ lang/en.lua
   ├─ lang/de.lua
   ├─ sh_greeter.lua
   ├─ sv_greeter.lua
   └─ cl_greeter.lua
```

Das Präfix einer Datei bestimmt, wo sie läuft: `sv_` auf dem Server, `cl_` auf den Clients (p_lib sendet sie), `sh_` auf beiden. Sprachdateien werden automatisch geladen.

## 2. Manifest

```lua
-- lua/p_lib_addons/greeter.lua
return {
    id = "greeter",
    name = "Greeter",
    version = "1.0.0",
    prefix = "greet",                -- Netzwerknachrichten greet.*, Convars greet_*, Tabellen greet_*
    requires = { p_lib = "^1.0" },
    uses = { "ui" },                 -- wir wollen das native Oberflächen-Kit
    root = "greeter/",
    files = { "sh_greeter.lua", "sv_greeter.lua", "cl_greeter.lua" },
}
```

## 3. Übersetzungen

```lua
-- lua/greeter/lang/en.lua
return {
    welcome = "Welcome {name}, {n} players are online",
    stats = { one = "You have been greeted {n} time", other = "You have been greeted {n} times" },
    title = "Greeter",
    config = { message = "Show the welcome message" },
    commands = { stats = "Show how many times you were greeted" },
}
```

```lua
-- lua/greeter/lang/de.lua
return {
    welcome = "Willkommen {name}, {n} Spieler sind online",
    stats = { one = "Sie wurden {n}-mal begrüßt", other = "Sie wurden {n}-mal begrüßt" },
    title = "Begrüßung",
    config = { message = "Willkommensnachricht anzeigen" },
    commands = { stats = "Zeigen, wie oft Sie begrüßt wurden" },
}
```

## 4. Gemeinsamer Code

```lua
-- lua/greeter/sh_greeter.lua
local A = PLib.Get("greeter")

A.Config.Define("message", { category = "general", type = "bool", default = true, replicated = true })
A.Perm.Register("use", "user", "Use the greeter")

A.Net.RegisterRequest("stats", {
    privilege = "use",
    rate = { 3, 1 },
    reply = { { "count", "u16" } },
})
```

## 5. Server

```lua
-- lua/greeter/sv_greeter.lua
local A = PLib.Get("greeter")

A.Storage.Define("visits", {
    columns = { { "steamid", "text", primary = true, size = 20 }, { "count", "integer", default = 0 } },
})

local counts = {}

A.OnPlayerReady(function(ply)
    local sid = ply:SteamID64()
    A.Storage.First("visits", { steamid = sid }, function(row)
        counts[sid] = (row and row.count or 0) + 1
        A.Storage.Upsert("visits", { steamid = sid, count = counts[sid] }, { "steamid" })
        if A.Config.Get("message") then
            A.Notify(ply, "welcome", { name = ply:Nick(), n = player.GetCount() }, PLib.NOTIFY_SUCCESS)
        end
    end)
end)

A.Net.Answer("stats", function(ply)
    return true, { count = counts[ply:SteamID64()] or 0 }
end)
```

Der Spieler bekommt nur einen Schlüssel und Argumente; der Text wird auf seiner Seite übersetzt, in seiner Sprache.

## 6. Client

```lua
-- lua/greeter/cl_greeter.lua
local A = PLib.Get("greeter")
local UI = PLib.UI

local function open(count)
    local frame = UI.Frame(A.L("title"), { w = 0.25, h = 0.2, minW = 320, minH = 160 })
    UI.Label(frame:GetBody(), A.L("stats", { n = count }), "lg"):Dock(TOP)
    frame:Open()
end

A.Commands.Add("stats", {
    realm = "client",
    privilege = "use",
    help = "commands.stats",
    run = function()
        A.Net.RequestAsync("stats"):Then(function(reply) open(reply.count) end)
    end,
})
```

Geben Sie `greeter stats` in die Konsole ein. Die Anfrage ist ratenbegrenzt und wird gegen die Berechtigung `greeter.use` geprüft, bevor sie `Answer` erreicht.

## 7. Was Sie gratis bekommen

- `greeter.message` erscheint im Einstellungsmenü (`p_lib menu`) für Superadmins, mit übersetztem Namen.
- `greeter help` listet die Befehle mit übersetzter Hilfe.
- Ein Spieler, der `greet.stats` flutet, wird abgeschnitten und gezählt (`p_lib netstats`).
- Fehlt p_lib oder ist es zu alt, lädt das Addon nicht, und der Grund wird ausgegeben.

## 8. Autovervollständigung in VS Code

Mit der Erweiterung Lua Language Server (`sumneko.lua`) fügen Sie die Definitionen von p_lib in die `.luarc.json` Ihres Addons ein:

```json
{ "workspace.library": ["pfad/zu/p_lib/luals/library"] }
```

Der Ordner `luals` liegt im [Repository](https://github.com/PatocheOnGit/p_lib/tree/main/luals). Sie bekommen Autovervollständigung, Dokumentation und Typprüfung für `PLib.*` und den Kontext `A.*`: `A.Confg` oder `A.Config.Define(42, ...)` werden unterstrichen.

Weiter geht es mit den [Grundbegriffen](./concepts), oder lesen Sie das [Lab](https://github.com/PatocheOnGit/p_lib/tree/main/p_lib_lab) als vollständiges Addon.
