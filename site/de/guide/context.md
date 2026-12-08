---
description: "Der p_lib-Addon-Kontext in GLua: Einstellungen, Netzwerknachrichten, Speichertabellen, Rechte, Befehle, Übersetzungen und Benachrichtigungen mit Präfix für Ihr Garry's-Mod-Addon."
---

# Der Addon-Kontext

```lua
local A = PLib.Get("my_addon")
```

Rufen Sie das am Anfang jeder Datei Ihres Addons auf. Es gibt überall dieselbe Tabelle zurück.

| Feld | Was es tut | Realm |
|---|---|---|
| `A.id`, `A.name`, `A.version`, `A.prefix`, `A.manifest` | Identität | beide |
| `A.Log.Debug/Info/Warn/Error(fmt, ...)` | Logs mit dem Namen des Addons | beide |
| `A.L(key, args, lang)` | übersetzter Text aus dem Namespace des Addons | beide |
| `A.Phrases(code, table)` | Texte zur Laufzeit hinzufügen | beide |
| `A.Key(key)` | `"my_addon." .. key` | beide |
| `A.Notify(recipients, key, args, kind)` | Benachrichtigung an Spieler, auf ihrer Seite übersetzt | Server |
| `A.Notify(key, args, kind)` | lokale Benachrichtigung | Client |
| `A.Config.*` | Einstellungen `my_addon.<key>` ([Einstellungen](./settings)) | beide |
| `A.Prefs.*` | Spieler-Präferenzen `<prefix>_<key>` | beide |
| `A.Perm.Register/Has/Name` | Berechtigungen `my_addon.<name>` | beide |
| `A.Net.*` | Netzwerknachrichten, Anfragen und Streams `<prefix>.<name>` ([Netzwerk](./networking)) | beide |
| `A.Storage.*` | Tabellen `<prefix>_<name>` ([Speicher](./storage)) | Server |
| `A.Commands.Add/ChatAlias` | Konsolen- und Chatbefehle ([Befehle](./commands)) | beide |
| `A.OnPlayerReady(fn(ply))` | der Client hat sein Lua geladen und Einstellungen und Berechtigungen erhalten | Server |
| `A.Data` | Schlüssel-Wert-Daten (Pack `data`) | Server |
| `A.Http` | ausgehende Anfragen, pro Addon begrenzt (Pack `http`) | Server |
| `A.Items` | Gegenstandsregistrierung und Inventare (Pack `items`) | beide |

Benachrichtigungsarten: `PLib.NOTIFY_INFO`, `PLib.NOTIFY_SUCCESS`, `PLib.NOTIFY_WARNING`, `PLib.NOTIFY_ERROR`.

## Spieler bereit

Eine Netzwerknachricht an einen gerade gespawnten Spieler kann ankommen, bevor sein Lua geladen ist. `A.OnPlayerReady` wartet auf den Handshake des Clients (Lua geladen, Einstellungen und Berechtigungen erhalten): Senden Sie Ihre Startdaten dort.

```lua
A.OnPlayerReady(function(ply)
    A.Net.Send("init", { money = getMoney(ply) }, ply)
end)
```

## Packs erweitern den Kontext

Packs fügen über `PLib.Addons.Extend(fn(A, manifest))` eigene Felder hinzu (`A.Data`, `A.Http`, `A.Items`). Ihr eigenes Bibliotheks-Addon kann dasselbe tun.
