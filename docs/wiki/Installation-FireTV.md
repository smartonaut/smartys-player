# Installation — Fire TV / Android TV (Schritt für Schritt)

> 👨‍👩‍👧 **Normalnutzer ohne PC?** → **[SMARTYS M3U PLAYER — Komplette Anleitung](Installation-FireTV-Nutzer)** (Down­loader-App + Code `2166692` — kein ADB nötig!)
> 👨‍💻 **Entwickler / fortgeschritten:** Anleitung unten.

## Variante A — Downloader-App (ohne PC, Empfehlung)

### Entwickler-Optionen → Unbekannte Quellen
1. **Einstellungen → Apps & Spiele → Unbekannte Quellen** (bei neuem Fire TV: Mein Fire TV → Entwickleroptionen)
2. **Downloader** auf „ZULASSEN" (erst nach Installation möglich)

### Downloader installieren
1. Fire TV → **Apps & Spiele** → suche **Downloader** → App von **AFTVnews.com** (665k+ Bewertungen)
2. **HERUNTERLADEN**

### Smartys Player laden
1. Downloader öffnen → Code eingeben: **2166692** (Permalink: https://aftv.news/2166692)
2. **INSTALLIEREN** → APK laden → **INSTALLIEREN**

Fertig fürs Einrichten: **[Nutzeranleitung mit Panel-Setup](Installation-FireTV-Nutzer)** (Player-ID + Passwort + M3U-URL).

## Variante B — APK direkt auf dem Fire TV (ohne PC)

### Entwickler-Optionen aktivieren
1. **Einstellungen → Mein Fire TV → Info**
2. Auf den Gerätetyp **7× schnell drücken** → „Entwickleroptionen" schaltet frei

### Download + Installation
1. **Downloads-App** auf dem Fire TV öffnen (oder Browser)
2. APK direkt von [player.smartys.tech](https://player.smartys.tech/download/player) laden — aktuell `0.8.57` / Build 76 (3,9 MB)
3. Beim ersten Öffnen: **„Apps aus unbekannten Quellen"** erlauben
4. APK öffnen → **Installieren** → fertig

## Variante C — ADB vom PC

### TV vorbereiten
Einstellungen → Entwickleroptionen → **Netzwerk-Debugging aktivieren** (IP + Port `5555` wird angezeigt).

### PC: ADB verbinden + installieren

```bash
adb connect 192.0.2.10:5555
adb devices                      # sollte das Gerät auflisten
adb install -r app-tv-release.apk
```

`-r` = vorhandene Version mit derselben Paket-ID und Signatur aktualisieren, ohne die App vorher zu löschen.

### App starten
Auf dem Fire TV aus dem Launcher — oder:
```bash
adb shell monkey -p com.smartys.iptv -c android.intent.category.LAUNCHER 1
```

## Troubleshooting

| Fehler | Ursache | Lösung |
|--------|---------|--------|
| `adb: device offline` | IP/Port falsch oder Debugging aus | Einstellungen prüfen, TV neustarten, erneut `adb connect` |
| „Signatur stimmt nicht überein“ | APK stammt aus einer anderen Build-/Signaturquelle | **Nicht einfach deinstallieren** — dabei gehen App-Daten verloren. Offizielle APK von [player.smartys.tech](https://player.smartys.tech/download/player) verwenden oder vorher im [Forum](https://forum.smartys.tech/) nachfragen |
| App verschwindet nach TV-Update | Fire TV Updates räumen Seiten-Apps manchmal weg | Variante A nochmal ausführen |
| Kein Ton/Bild bei HLS | Fire TV 1. Gen: Codec-Support | Einstellungen im Player: „Software-Decoder" aktivieren |

## Google TV / Android TV (sonstige)

Identisch zu Variante B, ADB heißt hier **„Netzwerk-Debugging"** unter „App-Einstellungen → Entwickleroptionen". App-ID ist dieselbe `com.smartys.iptv`.
