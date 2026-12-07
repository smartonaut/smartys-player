# FAQ und Fehlersuche

## Grundlegendes

### Enthält Smartys Player Fernsehsender oder Abos?

Nein. Die Software ist ein Player. Der **Demo-Modus** enthält ausschließlich fiktive Testinhalte. Für den normalen Betrieb hinterlegst du eine eigene, rechtmäßig bezogene Playlist. Veröffentliche deren Zugangsdaten niemals im Forum oder in Issues.

### Wo sehe ich die installierte Version?

In der App unter **Einstellungen / Konto / Info**, je nach Plattform. Für Fehlerberichte immer die dort angezeigte Version nennen. Die aktuellen Paketversionen stehen auf der **[Startseite des Wikis](Home)**.

### Bleiben Einstellungen bei einem Update erhalten?

Ein signiertes Update mit derselben Paket-ID bleibt normalerweise ein In-place-Update. Unter Android/Fire TV wird dafür `adb install -r` verwendet. **Nicht vorschnell deinstallieren:** Dabei können Player-ID, Playlist-Zuordnung, Favoriten und Einstellungen verloren gehen.

## Pairing und Playlist

### Was tun, wenn das Panel den Player nicht annimmt?

1. Player-ID und Passwort exakt wie auf dem Gerät eingeben.
2. Keine Leerzeichen am Anfang oder Ende übernehmen.
3. Am Gerät **Prüfen / Neu laden** ausführen.
4. Bei einem verschlüsselten Eintrag das eigens dafür gesetzte Sicherheits-Passwort auf dem Gerät eingeben.
5. Bei anhaltenden Fehlern nur die Player-ID und die Fehlermeldung melden — **kein Pairing- oder Sicherheits-Passwort**.

### Ist die Playlist öffentlich sichtbar?

Nein, sie soll nicht in Screenshots, Logs oder Forenbeiträgen auftauchen. Zugangsdaten gehören ausschließlich in die dafür vorgesehenen Felder. Für einen Bugreport reichen Sendername, App-Version und Fehlermeldung.

## EPG

### Provider liefert EPG, aber VOX, sixx oder andere Standardsender fehlen

Das war ein Fehler der alten Ladelogik: Das Panel wurde nur geladen, wenn der Provider **komplett** ohne EPG war. Aktuelle Versionen laden beide Quellen und ergänzen einzelne Lücken. Details und Voraussetzungen: **[EPG](EPG)**.

### Was tun, wenn weiterhin ein Sender leer bleibt?

1. App-Version mit der [Versionsliste](Home) vergleichen.
2. Einmal **EPG aktualisieren** beziehungsweise **Cache & Logos leeren** ausführen.
3. Nach dem Neuladen einige Sekunden warten; das Panel wird asynchron eingelesen.
4. Den exakten Sendernamen aus der Liste nennen. Ohne eigenen XMLTV-Kanaleintrag kann die App kein reales Programm erfinden.

### Darf einfach ein ähnlicher Sender als EPG verwendet werden?

Nein. Aliasse werden nur bei belegten Namensvarianten verwendet, etwa **Deluxe Musik → Deluxe Music**. Unterschiedliche Programme werden nicht stillschweigend gleichgesetzt.

## Wiedergabe

### Bild oder Ton fehlt

- Erst einen anderen Sender und den Demo-Modus testen. So lässt sich App-Problem und Playlist-/Streamproblem unterscheiden.
- Netzwerk und Zeit/Datum des Geräts prüfen.
- Auf Desktop zwischen den verfügbaren Engines wechseln, falls die Einstellung angeboten wird.
- Bei nur einem betroffenen Sender die Wiedergabe-URL **nicht öffentlich posten**; Sendername und Verhalten reichen für die erste Diagnose.

### LG: Entwickler-Apps verschwinden

Der LG Developer Mode ist befristet und kann nach Ablauf oder bestimmten TV-Updates erneut eingerichtet werden müssen. Danach die IPK erneut installieren. Die aktuelle Vorgehensweise steht unter **[Installation-webOS](Installation-webOS)**.

### Samsung: Installation wird mit Zertifikatsfehler abgelehnt

Das WGT muss für den Developer Mode und das Zielgerät passend signiert sein. Prüfe DUID, Zertifikatsprofil und eine höhere Paketversion. Siehe **[Installation-Tizen](Installation-Tizen)**.

## Kontakt und Fehlerberichte

- **[Forum](https://forum.smartys.tech/)** für Einrichtung und allgemeine Hilfe
- **[GitHub-Issues](https://github.com/smartonaut/smartys-player/issues)** für reproduzierbare Softwarefehler
- **[Releases und Änderungen](Changelog)** vor einem erneuten Test prüfen

Bitte immer: Plattform, Modell/Betriebssystem, App-Version, erwartetes Verhalten, tatsächliches Verhalten und reproduzierbare Schritte. Keine Passwörter, Tokens oder privaten Stream-URLs.
