# Smartys Player für iOS — Alpha

**Status: Alpha.** Live-TV, Filme, Serien, EPG und Offline-Downloads laufen auf
iPhone und iPad. Getestet auf **iPad Air** und **iPhone 16 Pro Max**.

SwiftUI + **MobileVLCKit** (Filme/Serien) und **AVPlayer** (Live-TV), gebaut in
der Cloud (GitHub Actions, `macos-26`), signiert und installiert ohne Mac über
[iLoader](https://github.com/nab138/iloader).

Versionslog: **[CHANGELOG.md](CHANGELOG.md)**

---

## Was schon geht

| Bereich | Stand |
|---|---|
| Live-TV | Senderliste, Gruppen, Favoriten, Suche, EPG-Zeile, Fortschritt der Sendung |
| Wiedergabe | **VLCKit** für MKV/TS/AVI inkl. AC3/E-AC3, **AVPlayer** für Live (PiP, AirPlay) mit automatischem VLCKit-Rückfall |
| Player-OSD | Laufzeitbalken, ±15 s, Bildanpassung, Tonspur, Untertitel, Auto-Ausblenden |
| Serien | **Abspann-Erkennung** mit automatischem Wechsel zur nächsten Folge |
| Offline | Filme, einzelne Folgen und **ganze Staffeln**; Speicheranzeige, Aufräumen |
| Bewertungen | TMDB **plus** IMDb, Rotten Tomatoes, Metacritic |
| EPG | XMLTV gestreamt geparst, „Jetzt/Danach", Programm-Raster, **Erinnerungen** |
| Weiterschauen | Position für Filme **und** Folgen |
| Kindersicherung | PIN (nur als Hash), einzelne Sender sperren |
| Profile | mehrere Zuschauer, jedes mit eigener Line (Keychain) |
| Aufnahme | `AVAssetDownload` für HLS, nur im Vordergrund |

## Was (noch) nicht geht

- **Untertitel-Suche** (OpenSubtitles) — eingebettete Untertitel lassen sich
  bereits wählen, externe noch nicht.
- **Catch-up** (Sendung von gestern) fehlt.
- **Keine Hintergrundaufnahme** — iOS erlaubt das nicht.
- Kein Timeshift, keine Timer-Aufnahmen.
- Kein App Store: Installation per Sideload, Profil läuft nach **7 Tagen** ab.

---

## Installieren (ohne Mac, 0 €)

### 1. Entwicklermodus am Gerät einschalten

Der Punkt erscheint in iOS erst, wenn das Gerät einmal per Kabel am Rechner hing.

> Einstellungen → **Datenschutz & Sicherheit** → runterscrollen →
> **Entwicklermodus** → einschalten → **Gerät neu starten** → nach dem
> Neustart bestätigen (PIN eingeben)

### 2. IPA herunterladen

<https://player.smartys.tech/ipa/SmartysPlayer-alpha.ipa> (48 MB)

### 3. iLoader holen

<https://github.com/nab138/iloader/releases/latest>
Windows: `iloader-windows-x64.msi` · Linux: `.deb`

### 4. Installieren

1. Gerät per USB anschließen, **entsperren**, „Diesem Computer vertrauen" tippen
2. iLoader starten, mit der **kostenlosen Apple-ID** anmelden
3. Gerät in iLoader auswählen, IPA importieren, **Installieren** drücken

### 5. App freigeben (einmalig)

Frisch installierte Entwickler-Apps starten auf iOS nicht, bis man ihnen
vertraut:

> Einstellungen → **Allgemein** → **VPN & Geräteverwaltung** →
> unter „Entwickler-App" den Eintrag mit **deiner Apple-ID** antippen →
> **„<Apple-ID> vertrauen"** → bestätigen

Danach startet Smartys Player normal.

### 6. Nach 7 Tagen

Die kostenlose Apple-ID signiert nur 7 Tage. Dann dieselbe IPA erneut durch
iLoader schicken — **Einstellungen, Favoriten und Downloads bleiben erhalten**,
solange die Bundle-ID gleich bleibt.

---

## Selbst bauen

Voraussetzung: nur ein GitHub-Konto, kein Mac.

```bash
git clone https://github.com/smartonaut/smartys-ios.git
cd smartys-ios
# Push auf main startet .github/workflows/build-ipa.yml
```

Der Workflow generiert das Xcode-Projekt per **XcodeGen** (das `.xcodeproj`
ist bewusst nicht eingecheckt), löst das VLCKit-Paket auf, baut eine
**unsignierte** IPA auf `macos-26` und legt sie als Artifact `ipa-build<N>` ab.
Die Build-Nummer steht im Dateinamen und in `CFBundleVersion` — in der App
sichtbar unter **Konto** (ganz unten).

Signiert wird nicht in der CI, sondern beim Installieren (iLoader).

### Vorflug prüfen

```bash
./tools/deploy.sh
```

Zeigt: neueste IPA, Abgleich mit dem letzten Code-Commit, Signaturstatus und
**alle** angeschlossenen Geräte samt installierter Version.

---

## Struktur

```
Sources/
  Models.swift            Xtream-Modelle (tolerante Decoder für Int/String)
  XtreamClient.swift      actor, API-Zugriff
  AppState.swift          Senderliste, Kategorien, URL-Bau
  VlcPlayback.swift       Wiedergabe-Engine (VLCKit), Spuren, Bildmodus
  VlcVideoView.swift      UIView-Brücke für VLCKits drawable
  SimplePlayerView.swift  Film-/Serien-Player mit OSD
  CreditsWatcher.swift    Abspann-Erkennung (Frame-Analyse)
  PlayerView.swift        Live-TV: AVPlayer + VLCKit-Rückfall, Erinnerungen
  PlayerLayerView.swift   AVPlayerLayer für SwiftUI
  ChannelListView.swift   Live-TV mit Gruppen, Favoriten, EPG-Zeile
  GroupPickerView.swift   Gruppen markieren, sortieren, verschieben
  EpgGrid.swift           Programm-Raster
  XmltvEpg.swift          XMLTV-Streaming-Parser + Tagescache
  VodScreens.swift        Filme, TMDB-Metas, Bewertungen, Weiterschauen
  SeriesScreens.swift     Serien, Folgen, Staffel-Downloads
  DownloadsStore.swift    Offline-Downloads (URLSession + AVAssetDownload)
  DownloadsView.swift     Download-Bereich mit Speicheranzeige
  RatingsService.swift    OMDb-Bewertungen über das Backend
  TmdbService.swift       TMDB-Metadaten über das Backend
  Erinnerungen.swift      lokale Mitteilungen vor Sendungsbeginn
  ResumeStore.swift       Wiedergabepositionen
  ParentalControl.swift   PIN, Kanalsperre
  ProfileStore.swift      Profile mit eigener Line
  Recorder.swift          Aufnahme (AVAssetDownload)
  RootView.swift          Tabs, PIN-Gate, Einstellungen
docs/
  alpha-anleitung.md      Anleitung für Tester
tools/
  deploy.sh               Preflight: Build, Signatur, Geräte
```

---

## Weg in den App Store (Plan, noch nicht gestartet)

Erst wenn genug Tester durch sind. Zwei getrennte Hürden:

**1. Lizenzen — unkritisch.**
- **MobileVLCKit** steht unter LGPL 2.1; im App Store zulässig, solange es
  **dynamisch** gelinkt wird (machen wir: `Frameworks/MobileVLCKit.framework`).
  VLC selbst steht im App Store, das ist gelebte Praxis.
- **TMDB** verlangt den Hinweis „This product uses the TMDB API but is not
  endorsed or certified by TMDB" — gehört in die App-Einstellungen.
- **OMDb** verlangt eine Quellenangabe bei der kostenlosen Stufe.
- **OpenSubtitles** (falls später) verlangt einen eigenen API-Key je App.

**2. Apple Review — die eigentliche Hürde.**
IPTV-Player fallen regelmäßig unter Guideline 5.2.3 (Urheberrecht): Apple
verlangt nachvollziehbar, dass die App nur legale Quellen abspielt. Praktisch
heißt das:
- Kein mitgeliefertes Abo, keine Senderliste im App-Bundle — nur eigene
  Zugangsdaten des Nutzers (haben wir so).
- Ein klarer Hinweis, dass der Nutzer für die Rechte der Quelle verantwortlich
  ist, plus AGB/Datenschutz im App Store Listing.
- Ein Demo-Modus ohne Zugangsdaten, damit der Reviewer etwas sieht.
- Rechnung: Ablehnungen sind bei dieser Kategorie normal. Ein Versuch kostet
  99 €/Jahr Entwicklerprogramm und mehrere Review-Runden — realistisch, aber
  ohne Erfolgsgarantie.

---

## Tester gesucht

Besonders interessant: Installation auf verschiedenen Geräten, Tempo der
Senderliste bei großen Lines, Dauer des **ersten** EPG-Laufs, Verhalten nach
30 Minuten Wiedergabe, und ob MKV-Filme durchgehend laufen.

Rückmeldungen bitte ins Forum: <https://forum.smartys.tech/d/12>
(Board: <https://forum.smartys.tech/?tag=smartys-player-ios>)

**In Screenshots Serveradresse, Benutzer und Passwort verdecken.**

---

*Smartys Player — unser Player, deine Lines.*
