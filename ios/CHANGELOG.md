# Versionslog — Smartys Player iOS

Alpha-Phase. Getestet auf **iPad Air** und **iPhone 16 Pro Max** (iOS 17+).
Installation ohne Mac über iLoader und eine kostenlose Apple ID.

Jeder Build kommt aus GitHub Actions (`macos-26`), unsigniert gebaut und lokal
bzw. auf dem Gerät signiert. Die **Build-Nummer** steht in der App unter
*Konto* — damit lässt sich immer sagen, was gerade installiert ist.

---

## build46 — Stabile Player-ID (deterministische Ableitung)

- **Neue Installationen ohne Keychain-ID** (neues Gerät, Keychain-Reset,
  Restore) bekommen ihre Player-ID jetzt nicht mehr per Zufall, sondern
  deterministisch aus gerätestabilen Merkmalen (IDFV + Gerätemodell)
  abgeleitet — SHA-256 nach der plattformübergreifenden Spezifikation
  (*PLAYER-IDENTITY.md*). Gleiches Gerät → gleiche ID, auch nach
  Neuinstallation.
- **Bestehende IDs wandern nie**: Eine vorhandene Keychain-ID hat absolute
  Priorität und wird unangetastet übernommen (nie geändert, nie neu
  abgeleitet); die Alt-Übernahme aus den UserDefaults bleibt erhalten.
- Ohne lesbare Merkmale wird wie bisher zufällig gewürfelt. Die Quelle der
  ID (`hw-v1`/`random`) liegt als eigenes Keychain-Item `player_id_source`
  ab (nur Diagnose). Keychain-Attribute (Service/Account/Accessibility)
  unverändert — bestehende Installationen finden ihre Einträge wie zuvor.
- **Unit-Tests** mit dem Spezifikations-Testvektor laufen jetzt in GitHub
  Actions mit, bevor die IPA gepackt wird.

## build43 — Bewertungen aus drei Quellen

- **OMDb-Bewertungen** im Film-Detail: IMDb, Rotten Tomatoes, Metacritic als
  Plaketten neben der TMDB-Note. Läuft über das eigene Backend
  (`/api/v1/ratings/<imdb_id>`, 7-Tage-Cache), der Key bleibt auf dem Server.
- Filme zeigen jetzt zwei Zeilen: `★ 8,4 / 10 · 38.412 Stimmen` (TMDB) und
  darunter `[IMDb 8.8] [RT 86%] [MC 74/100]`.

## build42 — Weiterführende Quellen

- Links im Film-Detail: **IMDb** (direkt über die TMDB-`imdb_id`) und
  **Filmstarts** (öffnet die Suche mit dem Filmtitel).
- Bewusst Links statt Scraping: filmstarts.de sperrt `/suchen/` per
  `robots.txt` für automatische Abrufe.

## build41 — TMDB-Bewertung

- Film-Detail zeigt Bewertung mit Sternen, Zahl und Stimmenzahl.
  (`vote_average` / `vote_count` kamen vom Backend bereits mit, wurden
  vorher nur nicht angezeigt.)

## build40 — Bildanpassung und Abspann-Sprung

- **Bildanpassung** im OSD: Original, Füllen, 16:9 erzwingen, 4:3 erzwingen.
- **Abspann-Erkennung** für Serien (Port der Desktop-Logik): alle 2,5 s ein
  Mini-Standbild, Helligkeit und Bewegung geprüft; aktiv in den letzten
  **7 Minuten**, drei Treffer in Folge (7,5 s) nötig. Erkannt → Overlay
  *„Abspann erkannt — nächste Folge in 5 s"* mit **Bleiben** / **Jetzt weiter**.
  Wechsel passiert im selben Player, auch über Staffelgrenzen.
- **Erinnerungen**: Glocke im Live-Player plant eine lokale Mitteilung
  15 Minuten vor Beginn der folgenden Sendung. Nochmal tippen bricht ab.

## build37 — Downloads aufräumen

- **Papierkorb** an jeder Zeile im Download-Bereich (auch für fehlgeschlagene
  Einträge, die nur im Index stehen).
- **„Fehlgeschlagene löschen"** in der Kopfleiste, erscheint nur wenn es
  solche Einträge gibt.

## build36 — Speicheranzeige

- Download-Bereich zeigt **freien Speicher**, Gesamtgröße, Belegung und den
  Anteil der Downloads. Warnung unter 3 GB.
- Pro Eintrag echte Größe: „1,2 GB von 3,4 GB" beim Laden, danach die
  gespeicherte Dateigröße.
- Wert über `volumeAvailableCapacityForImportantUsage` — der Speicher, den
  iOS wirklich freigibt.

## build35 — Serien offline

- **Download-Knopf je Folge** (Pfeil rechts in der Zeile) mit Status:
  Ring = lädt, Haken = fertig, Ausrufezeichen = fehlgeschlagen.
- **„Staffel laden"** im Staffelkopf, überspringt bereits vorhandene Folgen.

## build34 — Download-Speichern repariert

- Fehler *„CFNetworkDownload_….tmp konnte nicht nach Downloads bewegt werden"*
  behoben: Die Datei wird jetzt **synchron** im URLSession-Delegate
  verschoben. iOS löscht die temporäre Datei, sobald der Delegate zurückkehrt —
  ein späterer Task griff ins Leere.
- Zielordner wird vor dem Verschieben angelegt.

## build33 — Ladekreis im Player

- Der Spinner blieb dauerhaft über dem Bild: VLCKit meldet `buffering` und
  schickt danach kein verlässliches State-Event. Der Ladezustand wird jetzt
  beim ersten Bild zurückgesetzt und erscheint nur noch vor dem ersten Frame.

## build32 — MKV-Sperre entfernt

- Im Filmdialog war **„Abspielen" für alles außer MP4 deaktiviert** — ein Rest
  von vor dem VLCKit-Umbau, samt Hinweis „MKV-Unterstützung kommt mit VLCKit".
  Beides entfernt. Serien waren nicht betroffen.

## build31 — VLCKit

- Wiedergabe von Filmen, Serien und Downloads über **MobileVLCKit** statt
  AVPlayer: **MKV, TS, AVI** und die Audio-Codecs **AC3 / E-AC3** laufen.
- Zusätzlich im OSD: **Tonspur-Wahl** und **Untertitel-Wahl** (inkl. „Aus"),
  wenn die Datei mehrere Spuren mitbringt.
- **Live-TV bleibt bei AVPlayer** (Hardware-Decoder, PiP, AirPlay). Ein
  Watchdog schaltet automatisch auf VLCKit um, wenn AVPlayer den Stream nicht
  abspielt (Fehler oder 12 s ohne Bild); im OSD steht dann „VLC".
- IPA wächst dadurch von 2,3 MB auf **48 MB** (VLCKit bringt eigene Codecs mit).

---

## Grundfunktionen (Aufbau der Alpha, builds 1–30)

- **Live-TV** mit Senderliste, Gruppen, Favoriten, EPG (Jetzt/Danach,
  Programm-Raster mit Zeitachse) und Aufnahme (`AVAssetDownload`).
- **Filme & Serien** aus dem Xtream-Panel, Suche, Gruppen, TMDB-Metadaten
  (Beschreibung, Genres, Laufzeit, Besetzung) über das eigene Backend.
- **Player-OSD**: Laufzeitbalken mit Zeiten, ±15 s, Play/Pause,
  Auto-Ausblenden; im Live-Player Fortschritt der laufenden Sendung.
- **Weiterschauen** für Filme und Folgen.
- **Profile** mit eigener Line, Zugangsdaten im Keychain.
- **Kindersicherung**: PIN-Gate (SHA-256), Kanäle per Wisch sperren.
- **Gruppen-Verwaltung**: Reihenfolge per Ziehen, Ausblenden pro Bereich
  (Live, Filme, Serien).
- **Konto**: Build-Nummer sichtbar, Einstellungen für EPG/Cache/Speicher.

---

## Bekannte Lücken

- **Untertitel-Suche** (OpenSubtitles) noch nicht eingebaut — eingebettete
  Untertitel lassen sich bereits wählen.
- **Catch-up** (Sendung von gestern) fehlt; hängt davon ab, ob das Panel
  `tv_archive` liefert.
- **Aufnahmen** laufen als normaler Download, erscheinen nicht in einer
  eigenen Aufnahmen-Liste.
- Der Entwicklermodus muss nach einem iOS-Update u. U. neu aktiviert werden.
