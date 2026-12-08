---
description: "Konsolen- und Chatbefehle für Garry's-Mod-Addons mit p_lib: typisierte Argumente, Spielersuche, Dauern, Berechtigungen, übersetzte Hilfe."
---

# Befehle

Jedes Addon bekommt einen Konsolenbefehl (`command` aus dem Manifest, standardmäßig die ID) mit Unterbefehlen, typisierten Argumenten, Berechtigungen und übersetzter Hilfe.

```lua
A.Commands.Add("give", {
    privilege = "admin",                  -- my_addon.admin
    help = "commands.give",               -- Textschlüssel des Addons
    chat = { "give" },                    -- auch !give / /give im Chat
    args = {
        { "target", "player" },
        { "amount", "int", min = 1, max = 1000 },
        { "reason", "rest", max = 120, optional = true, default = "" },
    },
    run = function(ctx, args)
        giveMoney(args.target, args.amount)
        ctx:Reply("given", { name = args.target:Nick(), n = args.amount }, PLib.NOTIFY_SUCCESS)
    end,
})
```

```
my_addon give Bob 50 for the event
my_addon help
```

## Argumenttypen

| Typ | Akzeptiert | Optionen |
|---|---|---|
| `player` | Teil des Namens, SteamID, SteamID64, `#userid`, `^` oder `@me` (Sie selbst) ; mehrdeutige Namen werden abgelehnt | |
| `steamid` | SteamID oder SteamID64 | |
| `int`, `number` | Zahl | `min`, `max` |
| `string` | ein Wort (oder in Anführungszeichen), bereinigt | `max` |
| `rest` | der Rest der Zeile | `max` |
| `duration` | `30m`, `2h`, `1d`, `1h30m`, `perm` | `unit` (Einheit für eine Zahl ohne Suffix) |
| `bool` | `on/off`, `true/false`, `1/0`, `yes/no`, `oui/non` | |
| `enum` | einer der `values` | `values` |

Jedes Argument kann `optional = true` mit einem `default` sein.

## Kontext

`run(ctx, args)` erhält:

- `ctx.actor`: den Spieler oder `PLib.Console`;
- `ctx:Reply(key, args, kind)`: übersetzte Antwort (Benachrichtigung für Spieler, Konsolenzeile für den Server);
- `ctx:Print(text)`: rohe Konsolenzeile für den Ausführenden.

## Realms

Standardmäßig laufen Befehle auf dem Server: Auf einem Client eingegeben, wird die Zeile weitergeleitet und dort geprüft. `realm = "client"` läuft lokal auf dem Client (etwa um ein Fenster zu öffnen); `realm = "shared"` läuft dort, wo er eingegeben wird.

## Chat

`chat = { "word" }` fügt `!word` und `/word` hinzu (Präfixe in `p_lib.chatPrefixes`). `A.Commands.ChatAlias("shop")` lässt `!shop <sub> ...` den Befehl des Addons ausführen. Chatbefehle lassen sich mit `p_lib.chatCommands` abschalten.
