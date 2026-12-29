# Changelog — Smartys Player (alle Plattformen)

Detaillierte Versionlog je Plattform in den Unterordnern.

## Aktuelle Versionen (Stand 29.12.2026)

| Plattform | Version | Details |
|-----------|---------|---------|
| Linux Desktop (deb/rpm) | **2.4.3** | [desktop/CHANGELOG.md](desktop/CHANGELOG.md) |
| Windows Desktop (.msi) | **2.4.2** | [desktop/CHANGELOG.md](desktop/CHANGELOG.md) |
| LG webOS | **1.6.13** ausgeliefert (29.12.2026) | [webos/CHANGELOG.md](webos/CHANGELOG.md) |
| Samsung Tizen | **1.5.216** ausgeliefert (28.12.2026) | [tizen/CHANGELOG.md](tizen/CHANGELOG.md) |
| Android TV / FireTV | **0.8.58** (Build 77) | [firetv/CHANGELOG.md](firetv/CHANGELOG.md) |
| Enigma2 (Sat/Box, SF8008, VU+) | **0.5.46** ausgeliefert (28.12.2026) | [enigma2/CHANGELOG.md](enigma2/CHANGELOG.md) |
| iOS | private Beta | [ios/CHANGELOG.md](ios/CHANGELOG.md) |
| Android Handy | **0.8.10** | [firetv/CHANGELOG.md](firetv/CHANGELOG.md) |
| Fire TV Lite (alte Sticks) | **0.1.19** | [firetv/CHANGELOG.md](firetv/CHANGELOG.md) |

## 29.12.2026 — webOS 1.6.13

**webOS 1.6.13: Pairing mit dem Steuerkreuz erreichbar.** Die Ansichten
`view-pairing` und `view-unlock` hatten keine eigene Fokus-Gruppe — Hoch/Runter
suchte in den (ausgeblendeten) Home-Gruppen und passierte nichts; „Prüfen —
Playlist laden" war nur mit der Magic-Remote-Maus erreichbar. Neu sind die
Fokus-Gruppen `pairing` (beide Knöpfe) und `unlock` (Passwortfeld,
Entschlüsseln, Zurück); beim Öffnen der Ansicht springt der Fokus auf den
ersten Knopf, Hoch/Runter und Links/Rechts laufen durch die Knöpfe.
Ausgeliefert: `com.smartys.tech_1.6.13_all.ipk` (806190 B,
md5 c93f7793ee712f0901e83af5d7f9c539).

## 28.12.2026 — Tizen 1.5.216 und Enigma2 0.5.46

**Tizen 1.5.216: Jellyfin-Bibliothek aktualisiert sich von selbst.** Die App
bleibt auf dem Samsung-TV wochenlang offen, `jfVodLaden()` lief aber nur beim
App-Start (zusätzlich einmal bei komplett leerer Liste). Neuzugaenge in
Jellyfin — ein abendlicher Film-Import reicht — tauchten deshalb nie im
TV-Player auf, obwohl der Browser sie abspielte. Jetzt wird bei jedem Wechsel
auf den Filme-/Serien-Tab nachgeladen, wenn der Plan älter als 5 Minuten ist
(`state.jfZeit` als TTL); jeder Ladevorgang meldet sich als `JF-LADEN` in der
Telemetrie. Ausgeliefert: `SmartysIPTV-tizen-1.5.216.wgt` (985371 B,
md5 a0c49127ab786b6a350aad88de0f8f87), installiert auf UE43RU7179UXZ
(192.168.1.128). Signatur-Hinweis: Das TV-Paar ist das smartys208-Profil
(Jelly2Sams-Zertifikate) — ein `tizen install` mit dem aktiven
smartysm3uplayer-Profil lehnt der TV ab ("different certificate").

**Enigma2 0.5.46: Serien-Folgen und Filme stuerzen nicht mehr ab.** Mit
eingeschalteten „Sendern des Empfaengers“ endete der Klick auf eine
Serien-Folge in einem Softwarefehler der Box; nach drei solchen Fehlern
startet der Receiver von selbst neu. Die Adresse der Folge wird jetzt wieder
über die Anbieter-Line aufgeloest — wie bei Sendern ohne eigenen Empfang
auch. Dasselbe galt fuer die Film-Adresse: Filme aus der Line laufen wieder,
auch wenn zusaetzlich die Sender des Empfaengers eingeschaltet sind.
Ausgeliefert: `enigma2-plugin-extensions-smartysiptv_0.5.46_all.ipk`
(747128 B, md5 4cf8966bd62f0ec830ce54e42cb3606a). Auf der Vu+ Duo4K
(192.168.4.4) per `opkg install --force-reinstall` installiert und mit
GUI-Neustart (`init 4; init 3`) geladen — `opkg list-installed` meldet
0.5.46, Webif antwortet wieder. Registry `apps.json` stand noch auf 0.5.45
bei Datei 0.5.46 und ist korrigiert.

## 26.12.2026 — webOS 1.6.12 und Tizen 1.5.215

**webOS 1.6.7–1.6.12: Line und Jellyfin nebeneinander.** Die VOD-Ladewege
schlugen sich gegenseitig tot: `jfVodLaden()` ersetzte die Listen durch
Jellyfin-Eintraege (Line-Filme weg, 1.6.9), der Reiterwechsel zeichnete nur im
Lade-Zweig (leeres Raster trotz Daten, 1.6.11), und die Ladebedingung pruefte
„Liste nicht leer" statt „Line-Eintraege fehlen" — sobald Jellyfin-Filme
drinstanden, wurde die Line nie geladen (1.6.10/1.6.12). Jetzt wird gemischt
(Jellyfin vorn, Line hinten, nach Name/ID entdoppelt), der Reiterwechsel
zeichnet immer, und die Line laedt, sobald Line-Eintraege fehlen. Dazu 1.6.8
(Filme/Serien laden beim Oeffnen der Reiter) und 1.6.7 (Jellyfin-Anmeldung per
QR direkt im Panel, LAN-Adresse auch ohne webOSTV.js). Neuer Ordner
`webos/qrweb/` (Handy-Eingabeserver auf dem TV).

**Tizen 1.5.210–1.5.215: Wiedergabe haerten, Telemetrie reparieren.**
1.5.210 brachte den ersten VOD-Watchdog (Stillstand > 15 s -> Quelle neu
laden, gemerkte Position, max. 3 Versuche) und Fortsetzen beim Klick in die
Staffelliste; 1.5.211 drosselt die Resume-Schreibvorgaenge auf 15 s und raeumt
den Speicher im Player auf; 1.5.213 meldet jeden Schritt der
Wiedergabe-Kette sofort (`VOD-OK`/`VOD-SEEK`/`VOD-PLAY`) und heilt nur an
Positionen, die nachweislich liefen; 1.5.214 ist Stufe 1 des
Optimierungsplans (P0-1 bis P0-15: Listener-Abraeumen, kein Seek in MKVs ohne
Laenge, EPG nie parallel zur Wiedergabe und nur einmal gleichzeitig,
Live-Reconnect mit Backoff, wirksames „Cache leeren", abgesicherter Start);
1.5.215 legt `tel`/`tel1`/`telNow` auf `window` — sie lagen im IIFE des Shims,
jeder Aufruf aus der App lief stumm ins Leere, im Access-Log kamen nur
`BOOT`/`key`-Zeilen an.

**Ausgeliefert:** `player_webos` = `com.smartys.tech_1.6.12_all.ipk` (795.412 B,
md5 cc648f47c240c232f722b6d253488e55) und `player_tizen` =
`SmartysIPTV-tizen-1.5.215.wgt` (977.437 B, md5 c15f1efd453791e6a54fa996df3dcb15),
beide per `curl -sL` gegen die Dateien auf dem Download-Server geprueft.
Unveraendert: Android 0.8.58 (77), Desktop 2.4.3 / MSI 2.4.2, Enigma2 0.5.45.

## 23.12.2026 — Tizen 1.5.209: die beiden Linien zusammengefuehrt

- **`tizen/` steht jetzt auf 1.5.209.** Bis hierher liefen zwei Zweige
  getrennt: `master` mit 1.5.203 (Film-Beschreibungen ueber TMDB/OMDb,
  Knoepfe Beschreibung/IMDb) und der Zweig `epg-1.5.206` mit 1.5.207
  (Panel-EPG-Ergaenzung) und 1.5.208 (Logo oben rechts). Beide sind jetzt
  in einer Fassung vereint; am Code der 1.5.208 hat sich nichts geaendert.
- **Git-Divergenz ohne Force geschlossen:** der Merge-Commit `60bb669` hat
  beide Eltern (`0ef20c7` = 1.5.208, `4fd7656` = 1.5.203) und wurde als
  Fast-Forward auf `origin/master`, `github/main` und `github/master`
  geschoben — alle drei Refs stehen auf `60bb669`.
- **Ausgeliefert:** `player_tizen` = `SmartysIPTV-tizen-1.5.209.wgt`
  (972.549 B, MD5 `30f0c2938d1e52122c7748c01b4dc7cb`, signiert mit dem
  Jelly2Sams-Zertifikat). Download, Registry und Website zeigen 1.5.209;
  das Paket enthaelt `config.xml` 1.5.209 **und** `js/app.js`
  `APP_VERSION` 1.5.209.
- **Offen:** die Fassung ist gebaut und geprueft (Web-Build ohne Fehler,
  `node --check` auf `js/app.js`), aber noch nicht auf einem Samsung-TV
  gestartet. Test beim naechsten Geraetezugriff.

## 19.12.2026 — Quellbaeume webOS/Tizen/Enigma2/Desktop nachgezogen, drei Versionslogs ergaenzt

- **webos/ steht jetzt auf 1.6.6**, **tizen/ auf 1.5.208**, **enigma2/ auf
  0.5.45** und **desktop/ auf 2.4.3** — vorher 1.6.5 / 1.5.207 / 0.5.44 / 2.4.2.
  `firetv/` war mit 0.8.58 (Build 77) bereits aktuell. Die Nummern sind im
  Baum belegt: `webos/appinfo.json` + `webos/js/app.js` (APP_VERSION)
  `1.6.6`, `tizen/config.xml` + `tizen/js/app.js` `1.5.208`,
  `enigma2/CONTROL/control` `0.5.45`, `desktop/desktop/build.gradle.kts`
  `appVersion = 2.4.3`.
- **Registry-Downloads erneut gegengeprueft** (alle 200, Bytes und MD5 gegen
  die Dateien auf dem Download-Server): `player` 3.950.570 B
  `3cae08a2…`, `player_webos` 801.070 B `a73b7966…`, `player_tizen`
  961.635 B `f16a641f…`, `enigma2` 740.734 B `ffc730dd…`, `player_deb`
  234.378.522 B `4f957c5a…`, `player_rpm` 234.419.006 B `a2c7e771…`,
  MSI unveraendert 2.4.2 `430afdf1…`.
- **Versionslog im Forum ergaenzt** — die drei Fassungen vom 17.12. waren
  ausgeliefert, standen aber in keinem Thread: webOS 1.6.6 (Thread webOS,
  Post 74), Tizen 1.5.208 (Thread Tizen, Post 75), Enigma2 0.5.45
  (Thread Enigma2, Post 76). Alle drei mit `<h3>` gerendert und
  zurueckgelesen.
- Nicht mitkopiert: `build/`, `.gradle/`, Artefakte (`*.apk *.ipk *.wgt *.deb
  *.rpm *.msi`), `keystore*`, `certpw.txt`/`*.p12`/`*.pwd`,
  `js/geraet.js`, `feed/`, `*.bak*`. Der rsync hat entfernte Doku
  (`webos/README.md`, `INSTALLATION.md`, `LIZENZEN.md`, `splash.png`,
  `tools/test_identity.js`) aus dem Repo zurueckgeholt.

## 18.12.2026 — Android 0.8.58 und Desktop 2.4.3 ausgeliefert, Tabelle auf 17.12. nachgezogen

- **Android / Fire TV 0.8.58 (Build 77)** ist ausgeliefert
  (`download_name: SmartysM3UPlayer-v0.8.58-FireTV.apk`, 3.950.570 B,
  MD5 `3cae08a2a2669c453161b09bda026ffe`, versionCode 77): **Smartys-Logo oben
  rechts** in der Kopfzeile des Live-Players und in Filme/Serien/Meine Liste —
  nur Bedienoberflaeche, kein Wasserzeichen im Videobild.
- **Desktop 2.4.3 (Linux .deb/.rpm)** ist ausgeliefert: Logo rechts in der
  Tab-Leiste. `smartysiptv_2.4.3-1_amd64.deb` 234.378.522 B (MD5
  `4f957c5a6f473b12030107a3382f1efd`), `smartysiptv-2.4.3-1.x86_64.rpm`
  234.419.006 B (MD5 `a2c7e7716b53e4d4bd7d5cc8f8621cc2`) — das RPM wurde fuer
  diesen Stand neu gebaut, damit beide Linux-Strassen gleichauf sind.
  **Windows-MSI bleibt 2.4.2** (kein Windows-Build in dieser Runde).
- **firetv/** spiegelt den ausgelieferten Quellbaum (tv-Flavor 0.8.58/77,
  handy 0.8.10, lite 0.1.19): `CHANGELOG.md`, `app/build.gradle.kts`,
  `MainActivity.kt`, `MainViewModel.kt`, `VodScreens.kt`, neu
  `app/src/main/res/drawable/logo_smartys.png`.
- **Tabelle nachgezogen:** webOS **1.6.6**, Tizen **1.5.208**, Enigma2
  **0.5.45** waren am 17.12. auf Website und Registry gegangen, standen hier
  aber noch als 1.6.5 / 1.5.207 / 0.5.44 (Registry-Downloads unveraendert
  geprueft: `player_webos` 200/801.070 B, `player_tizen` 200/961.635 B,
  `enigma2` 200/740.734 B).
- Wiki-Seiten (Home, Changelog, Installation-FireTV/webOS/Tizen/Desktop-Linux/
  Desktop) auf die ausgelieferten Nummern gezogen; die Linux-Download-Links
  zeigen jetzt auf `player.smartys.tech/download/player_deb|player_rpm`
  (die GitHub-Release-Tags enden bei v2.4.2).

## 16.12.2026 — firetv-Quellbaum auf 0.8.57 nachgezogen, Android-Versionslog ergaenzt

- **firetv/** spiegelt jetzt den Quellbaum, der ausgeliefert wird: tv-Flavor
  **0.8.57 (Build 76)**, handy 0.8.10, lite 0.1.19 (vorher 0.8.56/75). Der
  Qwen-Rework lag seit 14.12. nur im Build-Repo; damit ist der ausgelieferte
  Stand erstmals oeffentlich nachvollziehbar.
- Neu im Baum: `app/proguard-rules.pro` (R8 aktiv), `LogMask.kt`,
  `CategoryPrefsTest.kt`.
- **Android-Versionslog nachgetragen** (Forum, Thread „Smartys M3U Player"):
  die 0.8.57 (14.12.) stand bisher nicht im Versionslog, obwohl sie seit dem
  14.12. der offizielle Download ist. Beitrag mit APK-Groesse, MD5 und
  Geraetebeleg (Cube 192.168.4.247: `versionName 0.8.57`, `versionCode 76`).
- Nicht mitkopiert: `build/`, `.gradle/`, `backups/`, Artefakte (`*.apk`),
  `keystore.properties`, `keystore/`, `firma.properties`, `.env*` und die
  Website-Kopien (`site-*`).

## 15.12.2026 — webOS 1.6.5 ausgeliefert (VOD-Timeout auf webOS)

- **LG webOS 1.6.5** ist ausgeliefert (IPK `com.smartys.tech_1.6.5_all.ipk`,
  800.966 B, MD5 `29c8fd20…`): Filme und Serien laden wieder — webOS brach die
  grossen `get_vod_streams`-/`get_series`-Antworten nach 15 s ab (Timeout 60 s,
  Live-Listen 30 s); am Geraet mit 36.728 Filmen und 8.891 Serien belegt.
- Basis wieder der als stabil erprobte Qwen-Stand: Filmansicht „Vorschau Style“
  (fokussiertes Cover auf 16:9 mit Tonvorschau) aktiv, Coverwand als Umschalter,
  Panel-Zugang in den Einstellungen, Zurueck aus einem Stream fuehrt in die Liste.
- Zwischenbauten 1.6.03 (VOD-Timeout) und 1.6.05 (Qwen-Revert) sind im
  webos/CHANGELOG dokumentiert; die 1.6.5 fasst sie zusammen.
- Registry `apps.json` (player_webos), Downloadseite und Installationsseite
  (8 Stellen, 782 KB) auf 1.6.5; WebOS-Quellbaum **webos/** im Repo auf 1.6.5.
- Android/FireTV-Tabelle auf den tatsaechlich ausgelieferten Stand 0.8.57
  (Build 76) korrigiert (war noch 0.8.56).

## 13.12.2026 (Nacht) — webOS 1.5.96 ausgeliefert, Enigma2-Registry korrigiert

- **LG webOS 1.5.96** ist ausgeliefert (IPK 683.586 B, MD5 `bc94fa31…`):
  Startblockade am 4K-OLED per A/B-Messung auf die Zusatzfelder der
  App-Beschreibung zurueckgefuehrt (System-Splash lag ~56 s ueber der App);
  `appinfo.json` auf das Kern-Minimum reduziert, Start wieder ~1,5 s.
- **Enigma2 0.5.44**: Registry-Eintrag `apps.json` trug noch `version: 0.5.38`
  bei Datei `…_0.5.44_all.ipk` — auf 0.5.44 korrigiert.
- Website und Installationsseite auf 1.5.96/683 KB, Versionsverlauf ergaenzt
  (webOS 1.5.96, Enigma2 0.5.44).

## 13.12.2026 — Quell-Sync: alle Plattformbaeume auf dem ausgelieferten Stand

Die Plattformordner in diesem Repo hinkten den Build-Repos hinterher (firetv
0.8.6/1.5.78, webos 1.5.78, tizen 1.5.203, enigma2 ohne Quellcode). Jetzt
spiegeln sie die Quelle auf RAIDEN:

- **firetv/** = Android-Repo, tv-Flavor **0.8.56 (Build 75)**, handy 0.8.10, lite 0.1.19
  (Kopfzeile oben links — Zurueck-Knopf + Sender-/Filmtitel blenden mit dem OSD).
- **webos/** = webOS-Quellbaum **1.5.96** (1.5.92/1.5.93 Start-Blockade behoben,
  1.5.91 EPG-Cache; seit der Nacht 13./14.12. ist 1.5.96 ausgeliefert).
- **tizen/** = Tizen-Quellbaum **1.5.207**.
- **enigma2/** = Enigma2-Quellbaum **0.5.44** (vorher nur Changelog und README).
- Nicht mitkopiert: Build-Ergebnisse (APK/IPK/WGT/deb/rpm/MSI), `build/`,
  `.gradle/`, `backups/`, Gradle-Distribution und die Geraetetabellen
  (`js/geraet.js` mit Seriennummern und Pairing-Passwoertern bleibt lokal).

## 12.12.2026 — webOS: EPG-Cache und EPG-JSON; Enigma2: Senderliste mit Programm-Karte

**webOS 1.5.83 – 1.5.91** (jede Zwischenversion gebaut, .ipk auf player.smartys.tech)

- **1.5.91 — EPG sofort bei jedem Start:** Das Kanal-Raster-Fenster liegt im
  IndexedDB. Der 30-MB-Abgleich laeuft nur noch einmal pro Stunde still im
  Hintergrund; vorher wurde bei JEDEM Start neu geladen (10-20 s Wartezeit).
- **1.5.89/1.5.90 — EPG vom eigenen Panel als JSON** (`panel.smartys.tech/epg/DE.json`):
  kein 37-MB-XML-Download und kein XML-Parsen mehr; die klassische Kette
  (Anbieter-XMLTV -> Panel-XML) bleibt als Rueckfall. Nachzug auf beiden
  Startwegen, In-Flight-Schutz gegen Doppel-Loads.
- **1.5.88 — kein Fernbedienungs-Stillstand beim EPG-Start:** Faellt das
  Worker-Skript aus (webOS 26 / Chrome 132 laedt file://-Worker teils nicht),
  springt die App sofort auf den klassischen Weg um; Warn-Timer 60 s -> 8 s,
  tote XHR 10-12 s statt 30-45 s.
- **1.5.87 — randloses Layout:** Overscan-Padding (12 px oben/unten, 24 px
  links/rechts) entfernt, Player und Menues laufen full-bleed.
- **1.5.85/1.5.86 — Textgroesse A+/A-** in den Einstellungen (Root-Zoom
  90-130 %, persistiert), 4K-Layout-Korrektur per `viewport width=1920`,
  Scroll-Hotfix (Ansicht springt beim Zoom nicht mehr nach oben).
- **1.5.83/1.5.84:** EPG-Raster-Fenster im IndexedDB, Ladeversuche fuer Cover
  wiederholen sich einmalig (4K-Screen, viele Kacheln).

**Enigma2 0.5.33 – 0.5.38** (jede Zwischenversion auf der Vu+ Duo4K gebaut)

- **0.5.38 — Senderliste mit Programm-Karte:** Senderlogo, laufender Titel,
  Laufzeitbalken und Danach-Titel stehen in einer Karte unter dem
  Vorschaufenster; ohne Vorschaufenster bleibt die Programmzeile unter der
  Liste. Senderlogos passen sich ihrem Platz an und laufen nicht mehr unter
  die Schrift; nachgeladene Logos erscheinen von selbst (kein Logo des
  vorigen Senders mehr), andere Bildformate werden angezeigt; OSD-Logo hat
  links mehr Platz.
- **0.5.36 — Texte in der Sprache des Receivers:** saemtliche Bildschirmtexte
  ueber eine Uebersetzungsstelle; mitgeliefert DE, EN, ES, FR, IT, NL, PL, PT,
  TR, UK, AR; Rueckfall auf Englisch. `tools/i18n.py` prueft bei jedem Build
  und jedem Push, dass jeder Text eine englische Fassung hat.
- **0.5.35 — Code-Review mit den openATV-Regeln:** Ruff ohne Befund, Pylint
  8,2/10; neun Fehler behoben (Suche, Sendergruppen, "Jetzt/Danach",
  EPG-Uebersicht, EPG-Zeiten eine Stunde daneben, Cover blockierten die
  Bedienung, Verbindungs-Waechter lief nach dem Verlassen weiter), Handy-
  Eingabe per Zugangswort gesichert, Zertifikatspruefung fuer HTTPS-Lines,
  atomares Schreiben der Einstellungsdatei.
- **0.5.33/0.5.34 — Rueckschalten auf den vorherigen Sender:** `currentlyPlayingServiceReference`
  ist auf openATV 8.1 eine Property (wurde mit `()` aufgerufen -> Exception),
  Sender wird jetzt frueh in `plugin.main()` gemerkt; beim Exit Decoder-Reset
  (`playService(leere Referenz)`) vor dem Re-Zap gegen das Standbild.
- **0.5.37:** Paket-Beschreibung nennt die Lizenz (MIT).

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
