---
description: "p_lib auf einem Garry's-Mod-Server installieren: Workshop-Objekt, Befehle, Rechte mit CAMI-Admin-Mods, Speicher mit SQLite oder MySQL, Einstellungsmenü."
---

# Installation (Serverbetreiber)

p_lib tut allein nichts: Sie installieren es, weil ein Addon es braucht.

## Auf einem Server

1. Fügen Sie das [Workshop-Objekt **p_lib**](https://steamcommunity.com/sharedfiles/filedetails/?id=3851389983) der Kollektion Ihres Servers hinzu (oder kopieren Sie den Ordner `p_lib` nach `garrysmod/addons/`).
2. Fügen Sie die auf p_lib gebauten Addons genauso hinzu.
3. Starten Sie den Server neu. Die Konsole zeigt:

```
[p_lib] v1.2.1 loaded in 65.0 ms (1 addon)
```

p_lib sendet sein eigenes Workshop-Objekt (Schriften und Symbole) über `resource.AddWorkshop` an die Spieler. Aus dem Workshop installiert, findet es die ID seines Objekts selbst; bei einer lokalen Kopie geben Sie die ID an: `p_lib config p_lib.workshopId "123456789"`.

::: warning Nur eine Kopie
Installieren Sie p_lib nicht zweimal (Workshop-Objekt und Ordner oder zwei Versionen). p_lib erkennt das und meldet es in der Konsole, den Superadmins und in `p_lib status`.
:::

::: tip Ausprobieren
[p_lib Lab](https://steamcommunity.com/sharedfiles/filedetails/?id=3851393586) zeigt jede Komponente und führt alle Tests im Spiel aus. [p_chat](https://steamcommunity.com/sharedfiles/filedetails/?id=3851692689), ein vollständiger Chat, ist das erste auf p_lib gebaute Addon.
:::

## Nützliche Befehle

| Befehl | Was er tut |
|---|---|
| `p_lib status` | Addons, Versionen, Ladezustand, Speichertreiber |
| `p_lib menu` oder `!plib` im Chat | Einstellungsmenü: Ihre Präferenzen und die Server-Einstellungen jedes Addons, das Sie ändern dürfen |
| `p_lib palette` | Befehlspalette (binden Sie eine Taste daran oder setzen Sie `p_lib_palette_key`) |
| `p_lib config <Schlüssel> <JSON>` | eine Einstellung über die Konsole ändern |
| `p_lib config_export <Addon>` / `config_import <Addon>` | die Einstellungen eines Addons in `data/p_lib/exports/` sichern oder wiederherstellen |
| `p_lib integrations` | erkannte Gamemodes und Addons (DarkRP, ULX, Fahrzeuge...) |
| `p_lib boot` | Ladezeit nach Phase und langsamste Dateien |

Die vollständige Liste steht in der [Befehlsreferenz](/reference/commands).

## Rechte

Ist ein Admin-Mod mit CAMI-Unterstützung installiert (ULX, SAM, sAdmin, xAdmin, FAdmin von DarkRP), registriert p_lib dort seine Berechtigungen: Vergeben Sie sie wie alle anderen. Ohne CAMI nutzt p_lib die Gruppen (`user`, `admin`, `superadmin`) und die Einstellung `p_lib.permissionOverrides`.

Jedes Addon bekommt eine Berechtigung `<Addon>.config` (standardmäßig superadmin), um seine Server-Einstellungen zu ändern.

## Datenbank

Standardmäßig speichert p_lib seine Daten in der SQLite-Datenbank des Servers. Für MySQL (Modul MySQLOO nötig) legen Sie `garrysmod/data/p_lib/database.json` an:

```json
{ "driver": "mysql", "host": "127.0.0.1", "port": 3306, "user": "gmod", "password": "...", "database": "gmod" }
```

Tabellen werden angelegt und neue Spalten automatisch ergänzt. Installieren Sie die MySQLOO-Version, die zum Server passt: GMod läuft standardmäßig mit 64 Bit, meist also `gmsv_mysqloo_win64.dll` oder `gmsv_mysqloo_linux64.dll`. `p_lib status` zeigt die Plattform, und die Konsole nennt die fehlende Datei.

## Außenwelt

Alles, was das Spiel verlässt, ist **standardmäßig aus**:

- ausgehende HTTP-Anfragen (`p_lib.httpEnabled`, erlaubte Hosts in `p_lib.httpHosts`);
- Bild-Downloads für Spieler (`p_lib.imageHosts`);
- Audio-Streams (`p_lib.audioDomains`).
