# Smartys Player

[![Platforms](https://img.shields.io/badge/platforms-webOS%20%7C%20Tizen%20%7C%20FireTV%20%7C%20Desktop-blue.svg)](#plattformen)
[![License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

Mediaplayer für alle Geräte: **Live-TV, Filme, Serien, EPG und lokale Wiedergabe** — vom Smart-TV bis zum Desktop. Desktop-Version soll den **VLC ersetzen**.

> Screenshots stammen ausschließlich aus dem **Demo-Modus** mit fiktiven Inhalten.

## Plattformen

| Plattform | Status | Download |
|-----------|--------|----------|
| LG webOS | produktiv | [Releases](https://github.com/smartonaut/smartys-player/releases) |
| Samsung Tizen | produktiv | [Releases](https://github.com/smartonaut/smartys-player/releases) |
| Android TV / FireTV | produktiv | [Releases](https://github.com/smartonaut/smartys-player/releases) |
| Desktop (Win/Mac/Linux) | in Entwicklung | [Releases](https://github.com/smartonaut/smartys-player/releases) |
| Android Handy (in Arbeit) | Beta | [Releases](https://github.com/smartonaut/smartys-player/releases) |
| iOS | private Beta | — |

## Features

**Live-TV & IPTV:**
- Live-TV & EPG (XMLTV, Fallback-Logik)
- Epginfo mit Sendezeit, Fortschritt, Videoformat
- Letzter Sender beim Zurückkehren aus Stream

**Medien:**
- VOD: Filme & Serien mit Cover, Beschreibung, Trailer
- Desktop: lokale Dateien & Playlists (VLC-Ersatz)

**Bedienung:**
- Favoriten & Merkliste
- Demo-Modus ohne echtes Backend
- Mehrsprachige Oberfläche

## Projektstruktur

```
smartys-player/
├── webos/           # LG webOS App (JavaScript)
├── tizen/           # Samsung Tizen App (JavaScript)
├── firetv/          # Android TV / Fire TV (Kotlin, ExoPlayer)
├── desktop/         # Desktop (Kotlin, Compose)
├── android-phone/   # Android Phone (in Arbeit)
├── ios/             # iOS (SwiftUI, private Beta)
├── backend/         # Backend für Metadaten
├── website/         # player.smartys.tech
├── shared/          # Gemeinsame Logik
├── docs/            # Dokumentation
├── demo/            # Demo-Daten
├── marketing/       # Screenshots, Marketing
└── sketchcs/        # Design-Sketches
```

## Installation

Siehe [docs/INSTALL-*.md](docs/) — pro Plattform.

## Demo-Modus

Für Tests ohne eigenes Abo: Einstellungen → **Demo-Modus aktivieren**. Alle Features mit fiktiven Inhalten.

## Lizenz

MIT — siehe [LICENSE](LICENSE).
