---
description: "Server-Einstellungen, Spieler-Präferenzen und Rechte in Garry's Mod mit p_lib: Schemas, Replikation, Einstellungsmenü, CAMI-Berechtigungen, Integration mit Admin-Mods."
---

# Einstellungen, Präferenzen, Rechte

## Server-Einstellungen

```lua
A.Config.Define("price", { category = "shop", type = "int", default = 50, min = 0, max = 100000, replicated = true })
A.Config.Define("currency", { category = "shop", type = "string", maxLength = 8, default = "$", replicated = true })
A.Config.Define("mode", { category = "shop", type = "enum", values = { "normal", "sale" }, default = "normal" })
A.Config.Define("banned", { category = "shop", type = "list", of = { type = "string", maxLength = 32 }, maxItems = 64, default = {} })
A.Config.Define("accent", { category = "look", type = "color", default = Color(79, 140, 255), replicated = true })

local price = A.Config.Get("price")
A.Config.OnChanged("price", "my_addon.cache", function(value, before) rebuildPrices() end)
```

- **Der Server ist maßgeblich.** Werte werden in der Datenbank gespeichert und überstehen Neustarts.
- `replicated = true` sendet den Wert an alle Spieler; andere Einstellungen gehen nur an Spieler, die sie bearbeiten dürfen.
- `secret = true` (Passwörter, Tokens, Webhooks): Der Wert landet nie in Logs und wird nie an Spieler gesendet, das Menü erlaubt nur, ihn zu ersetzen. Texteinstellungen, deren Name `password`, `token`, `secret`, `webhook` oder `apikey` enthält, werden in Logs ebenfalls verborgen.
- Jeder Wert läuft durch sein Schema: Ein ungültiger Wert aus einem Befehl, dem Menü oder einem Import wird abgelehnt.
- Priorität: in der Datenbank gespeicherter Wert, dann `A.Config.Override(key, value)` aus Ihrem Code, dann der Standardwert.
- Serverbetreiber ändern Einstellungen im Menü (`p_lib menu`) oder mit `p_lib config my_addon.price 75`. Dafür braucht es die Berechtigung `my_addon.config`.

Benennen Sie jede Einstellung in Ihren Sprachdateien unter `config.<key>`; das Menü zeigt den Namen in der Sprache des Spielers. Optionale Extras, angezeigt, wenn vorhanden:

- `config.<key>.desc`: eine Beschreibung unter dem Namen;
- `config.<key>.<Wert>`: der Name jeder Auswahl einer `enum`-Einstellung;
- `config.category.<Kategorie>`: die Überschrift jeder Kategorie (das Feld `category` der Einstellung, standardmäßig `general`).

```lua
-- lua/my_addon/lang/de.lua
return {
    config = {
        mode = { [""] = "Modus", desc = "Wie Bestellungen verarbeitet werden.", fast = "Schnell", safe = "Sicher" },
        category = { orders = "Bestellungen" },
    },
}
```

`[""]` ist der Name der Gruppe selbst: `mode = { [""] = "Modus", desc = "..." }` ergibt `config.mode` und `config.mode.desc`.

Beschreibungen, Auswahlnamen, Kategorieüberschriften und `[""]` brauchen p_lib 1.2 (`requires = { p_lib = "^1.2" }`); ältere Versionen zeigen nur den Namen.

### Schema-Typen {#schema-types}

| Typ | Optionen |
|---|---|
| `bool` | |
| `int`, `number` | `min`, `max` |
| `string` | `maxLength`, `minLength`, `pattern` (Lua-Muster), `raw` (ohne Bereinigung von Steuerzeichen) |
| `enum` | `values` |
| `list` | `of` (Schema der Elemente), `maxItems`, `minItems`, `unique` |
| `map` | `keys` (Schema der Schlüssel), `of` (Schema der Werte), `maxItems` |
| `struct` | `fields = { name = schema }` ; Felder können `default` oder `optional = true` haben ; unbekannte Felder werden abgelehnt |
| `color` | `Color(r, g, b, a)` |
| `steamid` | SteamID oder SteamID64, gespeichert als SteamID64 |
| `vector` | `Vector` |

Dieselben Schemas prüfen Netzwerkfelder, Webnachrichten, Gegenstandsdaten und gespeicherte Werte: `PLib.Schema.Check(def, value)` gibt `ok, normalized` zurück.

## Spieler-Präferenzen

```lua
A.Prefs.Define("compact", { type = "bool", default = false, help = "My addon: compact list" })
A.Prefs.Define("volume", { type = "number", default = 0.8, min = 0, max = 1, help = "My addon: volume" })

if A.Prefs.Get("compact") then ... end
```

Präferenzen sind Client-Convars (`mad_compact`), vom Spiel gespeichert, durch ihr Schema geprüft und im Menü unter „Meine Einstellungen“ aufgeführt. `userinfo = true` lässt den Server sie lesen (`ply:GetInfoNum`).

Spieler sehen den Namen Ihres Addons als Überschrift, dann einen Namen und eine Beschreibung für jede Präferenz, aus Ihren Sprachdateien: `prefs.<key>`, `prefs.<key>.desc` und `prefs.<key>.<Wert>` für die Auswahl einer `enum` (ein leerer Wert erscheint als „Wie auf dem Server“). Ohne sie nutzt das Menü `help`. Optionale Felder:

| Feld | Wirkung |
|---|---|
| `widget = "percent"` | Schieberegler in Prozent (Lautstärke, Deckkraft) ; `step` legt die Schrittweite fest |
| `widget = "key"` | Tastenwahl: klicken, Taste drücken; Rechtsklick entfernt sie |
| `widget = "language"` / `"theme"` | Liste der verfügbaren Sprachen oder Themes plus „Wie auf dem Server“ |
| `order` | Position in der Gruppe (kleinere zuerst) |
| `visible = function() ... end` | nur angezeigt, wenn die Funktion true zurückgibt (z. B. wenn eine Server-Einstellung es erlaubt) |
| `hidden = true` | nie aufgeführt (interne Werte wie eine gespeicherte Fensterposition) |
| `advanced = true` | nur mit `developer 1` aufgeführt |

Der technische Convar-Name wird Spielern nicht gezeigt. Diese Felder und Texte brauchen p_lib 1.2; ältere Versionen ignorieren sie.

## Rechte

```lua
A.Perm.Register("sell", "admin", "Sell items to other players")   -- Standardrang: user, admin oder superadmin

if A.Perm.Has(ply, "sell") then ... end
```

- Mit einem Admin-Mod, der CAMI unterstützt, wird die Berechtigung `my_addon.sell` dort registriert und wie jede andere vergeben.
- Ohne CAMI gilt der Standardrang, und `p_lib.permissionOverrides` ändert ihn (`{ "my_addon.sell": "superadmin" }`).
- Eine unbekannte Antwort bedeutet **nein**. Auf dem Client nutzt `PLib.Perm.Has(LocalPlayer(), name)` die vom Server gesendeten Berechtigungen.
- Berechtigungen in Netzwerkdefinitionen und Befehlen werden kurz geschrieben (`privilege = "sell"`) und automatisch mit Präfix versehen.
