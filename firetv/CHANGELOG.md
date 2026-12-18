# Changelog — Smartys Player (Android / Fire TV)

Neueste Aenderungen oben. Versionen ohne eigenen Eintrag waren Zwischenbauten
derselben Aenderungen (Versionsbump waehrend der Diagnose am Geraet).

## Unreleased — Review-Fixes 2026-12-14 (kein Build, kein Versionsbump)

Umsetzung des Code-Reviews `reports/firetv-review-2026-12-13.md`; Detail zu
jedem Punkt in `reports/rework-changelog-firetv.md`. Vor dem Release:
tv-Flavor bauen, Unit-Tests laufen lassen, R8-APK auf dem Stick pruefen.

- **P1:** PIN-Gate entsperrt jetzt auch 4-/5-stellige PINs (neue
  „✓ Entsperren"-Zeile + Initialfokus auf „1"); manuelle Kanalsortierung von
  O(n²) auf O(n) gebracht (ANR bei ~21.000 Sendern behoben); lite/Android-5-
  Absturz behoben (CredStore mit Software-AES-GCM-Fallback unter API 23).
- **P2 Sicherheit:** keine Line-Credentials mehr im Logcat (zentrale
  LogMask), kein Klartext-Passwort mehr in den Download-Prefs (URL nur im
  RAM, Resume ueber Provider-Index), Backup sichert nur noch die
  Player-Identitaet statt der verschluesselten Credentials, Fail-open-
  Verschluesselung auf fail-closed umgestellt, Debug-Auto-Login per Intent
  nur noch in Debug-Builds, Buero-LAN-Praefixe aus dem Quelltext in
  firma.properties (CAM_NETZE) verlagert, Release baut jetzt mit R8 +
  ProGuard-Regeln.
- **P2 Funktion:** VOD-/Serien-/EPG-/Replay-/Vorschau-URLs nutzen die
  EIGENE Line des Inhaltstraegers (providerIndex durchgaengig statt
  primaerer creds); Replay laeuft ueber den RobustLivePlayer (Watchdog
  reconnectet nicht mehr zurueck ins Live); „Ändern" der Kindersicherung
  verlangt die aktuelle PIN; Block-Verschieben in der Kategorieleiste
  repariert (inkl. 7 Unit-Tests); Kamera-Wand staffelt Decoder-Start jetzt
  tatsaechlich; LAN-Suche merkt den antwortenden Host statt einer
  abgeschnittenen Adresse; Vorschau-Player wird released (Leak) und die
  duplizierte Alt-Implementierung ist entfernt; MovieCard entruesselt
  Credentials nicht mehr pro Karte; XMLTV-Parse ohne SimpleDateFormat pro
  Sendung; ChannelGrid-Fokuscheck O(n) statt O(n²).
- **P3 (da trivial+sicher):** Live-Lookback-Guard, Recorder-Timeout +
  Plattenpruefung, HTTP-Status-Erkennung ohne Ziffern-Fehlalarm, Gold-Balken
  Intrinsic-Hoehe, dirBytes vom Composition-Thread, Pairing-Jobs an die
  Komposition gebunden, Bitmap-Downsampling, Profil-Loeschraumraumen,
  VOD-Position alle 30 s, doppelte zxing-Zeile und veraltete
  Versionsstrings entfernt.

## 0.8.56 (Build 75) — 13.12.2026

- **Kopfzeile oben links wie auf webOS:** Zurück-Knopf und Anzeige (Sendername
  beim Live-TV, Filmtitel beim Film) stehen jetzt oben links und werden
  GLEICHZEITIG mit dem OSD ein- und ausgeblendet. Ohne OSD ist oben nur noch
  das Bild zu sehen — vorher stand der Titelknopf im Film-Player dauerhaft
  über dem Bild, im Live-TV saß „Zurück" oben rechts.
- **Fokus-Sicherung beim Ausblenden (nur Film-Player):** Räumt die Kopfzeile
  den Fokus ihres Zurück-Knopfs nicht mehr rückstandslos ab, sondern gibt ihn
  an die Player-Fläche zurück — sonst wären nach dem Ausblenden keine Tasten
  mehr angekommen.
- Neue Komposable `PlayerTopBar` (MainActivity.kt), von Live- und
  VOD-Player gemeinsam genutzt.
- Vor der Änderung Snapshot: `backups/appsrc_topbar_20261213/`.

## 0.8.55 (Build 74) — 11.12.2026

- **EPG-Zeile im OSD tickt wieder:** Die Zeile (laufende Sendung, Balken,
  Uhr) wurde nur EINMAL pro Kanalbeitritt berechnet (`remember`) und friererte
  danach ein — wer stundenlang auf dem Sender blieb und dann OK drückte, sah
  noch die Sendung von oben („Dracula Untold" über 14:21 hinaus). Alle 15
  Sekunden rechnet das OSD jetzt Zeile, Balken und Uhrzeit neu, solange es
  offen ist.
- **OSD-Aufruf prüft die EPG-Frische:** Sind die EPG-Daten älter als 2 Stunden
  oder läuft für den Kanal gerade „keine“ Sendung, stößt der OK-Aufruf eine
  Nachladung an (5 Minuten Drossel, im Hintergrund). Zusätzlich bleibt der
  Datenstand bei Fehlschlag unangetastet.
- **OSD über die volle Breite:** Der 520-dp-Kasten unten links ist jetzt ein
  Balken unten über die ganze Bildschirmbreite im gleichen Stil (gleiche
  Farben, obere Ecken gerundet).
- **Uhrzeit rechts im OSD:** aktuelle Uhr in fett rechts neben Kanalname.
- Vor der Änderung Snapshots: `backups/appsrc_..._osd-0.8.55.tgz` +
  `backups/edits-0.8.55.diff`.

## 0.8.54 (Build 73) — 10.12.2026

- **Line-Dialog scrollbar:** Bei 9+ Lines wurde im "Line für Profil"-Dialog der Inhalt
  höher als der Screen und war ohne Modifier nicht scrollbar — auf dem Fire-TV blieben
  die Lines ab dem 6. Eintrag unsichtbar. Das Dialog-Column hat jetzt `verticalScroll`,
  alle Lines sind über die Fernbedienung erreichbar.

## 0.8.53 (Build 72) — 06.12.2026

- **Panel-EPG ergänzt einzelne Provider-Lücken:** `panel.smartys.tech/epg/DE.xml`
  wird immer zusätzlich geladen; Anbieter und optionaler eigener Link behalten
  Vorrang. Fehler oder kaputtes XML einer Quelle löschen keine anderen Daten.
- Getrennte, atomar aktualisierte EPG-Indizes; speicherschonendes Panel-Zeitfenster
  für Fire-TV-Geräte. Liste, OSD und EPG-Raster zeichnen nach dem Nachladen neu.
- Namensreinigung für internationale Prefixe tatsächlich korrigiert; Aliasse
  Sky Cinema Premieren → Sky Cinema Premiere und Deluxe Musik → Deluxe Music.
- 19 Unit-Tests plus echter Panel-Test für alle 19 gemeldeten Standardsender.
  DAZN Bar 1 wird ohne eigene EPG-Quelle nicht fälschlich auf DAZN 1 abgebildet.

## 0.8.52 (Build 71) — 05.12.2026

- **Kanalnamen-Bereinigung (`cleanDisplayTitle`):**
  Entfernt führende internationale Länder-Tags (`[DE]`, `|TR|`, etc.) und Kürzel (`DE -`, `UK :`, etc.)
  in der Senderliste sowie im OSD-Player.
- **OSD-Timer:**
  Auto-Hide-Dauer beim Senderwechsel auf 5 Sekunden angeglichen.

## 0.8.50 (Build 69) — 26.11.2026

- **Kamera-Wand: Raster-Modus.** Der Server setzt alle Kameras per
  ffmpeg-xstack zu EINEM HLS-Stream zusammen (`/hls/wall/index.m3u8`); das
  Geraet dekodiert einen Strom statt fuenf. Umschalten per MENU/INFO oder
  Knopf — die Bedienleiste blendet nach 6 s aus und ist per Fernbedienung
  nicht zuverlaessig erreichbar.
- **Kein Standby mehr bei stummen Kamera-Streams.** Fire OS hielt das Geraet
  fuer unt taetig und schickte den Fernseher nach ~20 Minuten per CEC in
  Standby. Die Wand meldet jetzt eine laufende Wiedergabe an (MediaSession),
  haelt einen PARTIAL_WAKE_LOCK und spielt einen unhoerbaren 19-Hz-Ton.
- **Basis-Adresse** der Raster-URL wird aus den geladenen Kameras abgeleitet —
  ohne gespeicherten Server war die URL relativ und der Player forderte nie
  etwas an (0 Zugriffe).
- **Firmenserver-Adresse** kommt aus `firma.properties` (Build-Zeit,
  `BuildConfig.FIRMA_SERVER`, nicht versioniert) statt aus dem Quelltext.

## 0.8.47 — 26.11.2026

- Kamera-Wand haelt das Geraet wach (Ton + MediaSession + WakeLock).

## 0.8.44 (Build 63)

- Kamera-Wand, Fokus-Navigation, Vollbild, Quellen-Schalter.
