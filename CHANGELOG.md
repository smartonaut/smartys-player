# Changelog — Smartys Player (alle Plattformen)

Detaillierte Versionlog je Plattform in den Unterordnern.

## Aktuelle Versionen (Stand 11.12.2026)

| Plattform | Version | Details |
|-----------|---------|---------|
| Linux Desktop (deb/rpm) | **2.4.2** | [desktop/CHANGELOG.md](desktop/CHANGELOG.md) |
| Windows Desktop (.msi) | **2.4.2** | [desktop/CHANGELOG.md](desktop/CHANGELOG.md) |
| LG webOS | **1.5.82** | [webos/CHANGELOG.md](webos/CHANGELOG.md) |
| Samsung Tizen | **1.5.207** | [tizen/CHANGELOG.md](tizen/CHANGELOG.md) |
| Android TV / FireTV | **0.8.55** (Build 74) | [firetv/CHANGELOG.md](firetv/CHANGELOG.md) |
| Enigma2 (Sat/Box, SF8008, VU+) | **0.5.32** | [enigma2/CHANGELOG.md](enigma2/CHANGELOG.md) |
| iOS | private Beta | [ios/CHANGELOG.md](ios/CHANGELOG.md) |
| Android Handy | in Portierung | [Issue #1](https://github.com/smartonaut/smartys-player/issues/1) |

## 11.12.2026 — Android-OSD: tickende EPG-Zeile, frische Daten, volle Breite

**Android 0.8.55 (Build 74)**

- **EPG-Zeile im OSD tickt wieder:** Zeile, Balken und Uhr wurden nur einmal pro
  Kanalbeitritt berechnet und froren danach ein — nach Stunden auf einem Sender
  zeigte das OSD noch die Sendung von oben. Alle 15 Sekunden wird jetzt neu
  gerechnet, solange das OSD offen ist.
- **OSD-Aufruf prüft die EPG-Frische:** Sind die Daten älter als 2 Stunden oder
  läuft gerade „keine“ Sendung, stößt OK eine Nachladung an (5-Minuten-Drossel).
- **OSD über die volle Breite**, Uhrzeit fett rechts neben dem Kanalnamen.

## 10.12.2026 — Enigma2 am Gerät stabilisiert, Android Line-Dialog

**Android 0.8.54 (Build 73)**

- **Line-Auswahl im Dialog scrollbar:** bei 9+ Lines war der Dialog höher als der
  Bildschirm, die Lines ab dem 6. Eintrag blieben unsichtbar. Das Dialog-Column
  hat jetzt `verticalScroll` — alle Lines sind per Fernbedienung erreichbar.

**Enigma2 0.5.21 – 0.5.32** (jede Zwischenversion am Gerät gebaut)

- **0.5.21/0.5.22/0.5.23/0.5.24/0.5.29 — Live-TV-Senderliste wieder stabil:**
  `cannot unpack non-iterable NoneType` (epgbackup liefert bei fehlender Quelle
  `None`) und `list indices must be integers or slices, not str` (alter
  Listen-Cache mit `live_streams` als Liste) sind abgefangen; `Channellist._fetch()`
  gibt immer ein Tupel zurück, `list_cache_put` erzwingt das dict-Schema.
- **0.5.22 — Statuszeile:** LAN-IP, WAN-IP und App-Version zusammen im Footer.
- **0.5.25 — EXIT fragt nach** und stoppt laufende Streams (kein Rest-Stream).
- **0.5.26 — Update-Falle:** `plugin.py` leert beim Öffnen den Modul-Cache, damit
  nach einem `opkg install` nicht der alte Python-Code weiterläuft.
- **0.5.27/0.5.28 — Traceback-Logging** nach `/home/root/logs/smarty_debug.log`.
- **0.5.30/0.5.31 — Standbild im Vollbild-Player behoben:** die Live-Vorschau hält
  den exteplayer3-Decoder; vor dem Vollbild wird der Vorschau-Service gestoppt und
  der Decoder per `playService(None)` zurückgesetzt. Beim Beenden holt die App den
  vorherigen Sender zurück.
- **0.5.32 — EPG-Cache 24 h → 3 h** plus `refresh_if_stale()`: beim Öffnen der
  Senderliste wird bei Überschreitung der TTL im Hintergrund nachgeladen (ProSieben
  Maxx zeigte abends noch den Vormittags-Stand).

## 09.12.2026 — EPG-Aliase (webOS) und Enigma2-Fehlerfestigkeit

**webOS 1.5.81 / 1.5.82**

- **1.5.81 — EPG für Sky Bundesliga 1–10 wieder da:** die Line schreibt „SKY BUNDESLIGA n (UHD) [EVENTS-ONLY]“, das Panel-EPG führt „Sky Sport Bundesliga n“; 11 Alias-Einträge schließen die Brücke (auch Bundesliga 4K und die Events-only-Varianten 2–10)
- **1.5.82 — EPG für Sky Cinema Premieren +24:** Alias „SKY CINEMA PREMIERE +24 4K“ → „Sky Cinema Premieren +24“ (72 Programmeinträge); „No Data“-Platzhalter der Panel-Quelle (52 Kanäle) werden beim Parsen verworfen, OSD zeigt ehrlich „Kein EPG“

**Enigma2 0.5.17 – 0.5.20**

- **0.5.17 — Live-TV-Crash gefixt:** Backend-Fehlerantworten kommen als HTTP 200 mit `{"error": …, "status": false}`; das Objekt landete in der Kategorie-Sortierung (`'str' object has no attribute 'get'`). `api.py` wirft jetzt `ApiError`, der Kategorie-Screen zeigt einen Fehlereintrag
- **0.5.18 — Line-Verbindungstest** in den Einstellungen plus verständliche Fehlermeldungen (Provider-Block statt Hoster-Fachtext, Netzfehler getrennt)
- **0.5.19 — Last-Good-Liste** je Line (Kategorien und Inhalte) in `/etc/enigma2/.smartysiptv-listcache.json`; bei Backend-Fehlern läuft die letzte gute Liste, Statuszeile mit Zeitstempel
- **0.5.20 — Einstellungen zeigen LAN-IP und externe IP** (WAN non-blocking per Thread + eTimer-Poll, OK lädt neu)

## 06.12.2026 — Gemeinsamer Stand

Alle Plattformen wurden heute auf einen Funktionsstand gebracht:

- **Panel-EPG-Fallback überall:** Fehlende Sender einzelner Provider werden aus `panel.smartys.tech/epg/DE.xml` ergänzt (VOX, sixx, 3sat, arte etc.) — auch wenn der Provider selbst EPG liefert; Provider-Daten behalten Vorrang
- **EPG-Backup-Kette:** Provider-EPG → Panel-XML → Rytec (Enigma2), streamend geparst ohne RAM-Blowup
- **Desktop-Engine-Separation:** Linux-Pakete nur noch Linux-libVLC/libmpv, Windows-MSI nur Windows-Binaries (keine Fremd-Binaries mehr mitgeschleppt)
- **Enigma2-Infobar wie webOS/Tizen:** Senderlogo links, Uhrzeit/OSD-Auflösung, EPG + ProgressBar, Auto-Hide 5 s
- **Cache leeren** (Enigma2): Neuer Einstiegspunkt „Cache & Logos leeren"

Detail je Plattform in den Unterordner-Changelogs.

## Ältere Versionen

Je Plattform in den Unterordnern — jeweils neueste Einträge oben.
