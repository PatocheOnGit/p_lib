---
description: "Wie p_lib in Garry's Mod funktioniert: Manifeste statt Autorun, Ladereihenfolge, Realms über Dateipräfixe, Addon-Kontexte mit Präfix, Module, Packs und Release-Builds."
---

# Grundbegriffe

## p_lib lädt die Addons

Garry's Mod führt die Dateien in `lua/autorun/` in einer Reihenfolge aus, die Sie nicht steuern, sodass ein Addon vor der Bibliothek laufen kann, die es braucht. p_lib beseitigt das Problem: Ein Addon hat **kein Lade-Autorun**, nur ein Manifest in `lua/p_lib_addons/`. Beim Start:

1. lädt p_lib seinen Kernel und seine Dienste;
2. liest es alle Manifeste, prüft sie und die Versionsbereiche;
3. sortiert es die Addons nach Abhängigkeiten (`requires`, `after`); ein Zyklus deaktiviert nur die beteiligten Addons;
4. lädt es die optionalen Module, die mindestens ein Addon in `uses` angefordert hat;
5. lädt es jedes Addon: seine Sprachdateien, dann seine `files` der Reihe nach, dann die `dropins`-Ordner, die andere Addons gefüllt haben.

Ein fehlschlagendes Addon wird isoliert: Der Fehler wird ausgegeben, abhängige Addons werden übersprungen, die anderen laden normal. `p_lib status` zeigt den Zustand jedes Addons und den Grund eines Fehlers; Superadmins werden im Spiel informiert.

## Der Realm kommt aus dem Dateinamen

| Präfix | Läuft auf | An Clients gesendet |
|---|---|---|
| `sv_` | Server | nein |
| `cl_` | Client | ja |
| `sh_` (oder ohne Präfix) | beiden | ja |

`tests/*` oder `lang/*` in `files` lädt einen ganzen Ordner in alphabetischer Reihenfolge.

## Der Kontext

`PLib.Get(id)` gibt den Kontext des Addons zurück. Alles darin hat schon ein Präfix:

| Sie schreiben | Daraus wird |
|---|---|
| `A.Config.Define("price", ...)` | Einstellung `my_addon.price` |
| `A.Net.Register("buy", ...)` | Netzwerknachricht `mad.buy` (Präfix `mad`) |
| `A.Prefs.Define("compact", ...)` | Client-Convar `mad_compact` |
| `A.Storage.Define("orders", ...)` | Tabelle `mad_orders` |
| `A.Perm.Register("sell", ...)` | Berechtigung `my_addon.sell` |
| `A.L("shop.title")` | Text `my_addon.shop.title` in der Sprache des Spielers |

Zwei Addons kommen sich nie in die Quere, und Sie vergessen nie ein Präfix. Siehe [Der Addon-Kontext](./context).

## Module und Packs {#modules-and-packs}

Kernel, Dienste und Werkzeugkasten werden immer geladen. Der Rest wird nur geladen, wenn ein Addon ihn in `uses` aufführt:

| Name | Inhalt |
|---|---|
| `dev` | Testreihen und Benchmarks |
| `ui` | natives Oberflächen-Kit |
| `web` | HTML-Oberflächen-Kit |
| `world` | Traces, Zonen, Spielerzustand, Eingabe, Uhr, Chat, Audio, 3D2D, Kamera, Effekte |
| `integrations` | Adapter für Gamemodes und Addons hinter Fähigkeiten |
| `http` | ausgehende Anfragen (Server) und Bild-Downloads (Client) |
| `data` | Schlüssel-Wert-Speicher, sichere JSON-Dateien, Export von Einstellungen |
| `items` | Gegenstandsregister und Inventare |
| `bases` | Waffen- und Entity-Basen |
| `screens` | auf Entities gezeichnete Web-Apps (lädt `web`) |

## Der Server entscheidet

Clients senden nur Absichten. Jede Nachricht eines Clients wird mit einem festen Schema dekodiert, auf Größe geprüft, ratenbegrenzt und gegen eine Berechtigung geprüft, bevor Ihr Handler läuft; Ihr Handler prüft trotzdem die Fakten (hat der Spieler das Geld, ist die Entity nah genug). Webseiten folgen derselben Regel: Ein Button auf der Seite sendet eine Anfrage, ein Lua-Handler prüft sie, und der Server entscheidet. Siehe [Sicherheitsregeln](/guide/security).

## Release-Builds

Eine Entwicklungskopie behält eine Datei pro Modul, damit lässt es sich gut arbeiten. Ein Release-Build bündelt das Lua eines Addons in wenige Dateien: Der Server lädt p_lib und das Lab in etwa 65 ms statt 500 ms, weil Garry's Mod für jede gesendete und kompilierte Datei feste Kosten zahlt. Werden ein Release und eine Entwicklungskopie zusammen installiert, wird das gemeldet.
