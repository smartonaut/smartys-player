# Smartys Player

[![Website](https://img.shields.io/badge/Website-player.smartys.tech-gold)](https://player.smartys.tech/)
[![Wiki](https://img.shields.io/badge/Dokumentation-Wiki-blue)](https://github.com/smartonaut/smartys-player/wiki)
[![License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

**IPTV und Medienwiedergabe auf Smart-TV, Fire TV, Desktop und mobilen Geräten.** Live-TV, Filme, Serien, XMLTV-EPG, Senderlogos, Favoriten und ein legaler Demo-Modus mit fiktiven Inhalten.

> Smartys Player ist ein **Player**, kein TV-Anbieter. Es werden keine Senderabos, Zugangsdaten oder Pay-TV-Lines mitgeliefert. Eigene Inhalte kommen aus deinen eigenen, rechtmäßig bezogenen Playlists.

## Downloads

| Plattform | Aktuelle Paketversion | Download |
|---|---:|---|
| Windows 10/11 x64 | **2.4.2** | [MSI](https://github.com/smartonaut/smartys-iptv-desktop/releases/download/v2.4.2/SmartysIPTV-2.4.2.msi) |
| Linux Debian/Ubuntu x64 | **2.4.2** | [DEB](https://github.com/smartonaut/smartys-iptv-desktop/releases/download/v2.4.2/smartysiptv_2.4.2-1_amd64.deb) |
| Linux Fedora/RHEL/openSUSE x64 | **2.4.2** | [RPM](https://github.com/smartonaut/smartys-iptv-desktop/releases/download/v2.4.2/smartysiptv-2.4.2-1.x86_64.rpm) |
| Android TV / Fire TV | **0.8.53**, Build 72 | [APK](https://player.smartys.tech/download/player) |
| LG webOS | **1.5.80** | [IPK](https://player.smartys.tech/download/player_webos) |
| Samsung Tizen | **1.5.207** | [WGT](https://player.smartys.tech/download/player_tizen) |
| Enigma2 | **0.5.16** | [Downloadbereich](https://player.smartys.tech/#enigma2) |
| Android Smartphone | **0.8.10** | [APK](https://player.smartys.tech/download/player_handy) |
| iPhone / iPad | Alpha | [IPA und Sideloading-Hinweise](https://github.com/smartonaut/smartys-player/wiki/Installation-Mobile) |

Die Nummern sind **echte Paketversionen**, nicht eine künstlich vereinheitlichte Marketingnummer. Der gemeinsame Funktionsstand und die Änderungen stehen im **[Changelog](CHANGELOG.md)**.

## Schnellstart

1. **[Installationsübersicht im Wiki](https://github.com/smartonaut/smartys-player/wiki/Installation)** öffnen.
2. Paket für das eigene Gerät installieren.
3. Zum Testen den **[Demo-Modus](https://github.com/smartonaut/smartys-player/wiki/Demo-Modus)** verwenden **oder** das Gerät über das [Smartys Panel](https://panel.smartys.tech/) mit einer eigenen Playlist koppeln.
4. Hilfe steht in **[FAQ](https://github.com/smartonaut/smartys-player/wiki/FAQ)**, **[EPG-Anleitung](https://github.com/smartonaut/smartys-player/wiki/EPG)** und im **[Forum](https://forum.smartys.tech/)**.

## Funktionen

- **Live-TV:** Senderliste, Nummern-Direktwahl, Senderlogos, OSD mit Jetzt/Danach und Fortschritt.
- **EPG:** Provider-XMLTV plus ergänzendes Panel, Namens-/Alias-Zuordnung und plattformspezifische Caches.
- **Medien:** Filme und Serien mit Cover, Details, Suche, Favoriten und Merkliste.
- **Bedienung:** Fernbedienungs-Fokus auf TV-Geräten, Touch-Layout auf Mobilgeräten, Desktop-Bedienung unter Windows/Linux.
- **Transparenz:** Demo-Modus mit fiktiven Inhalten; keine privaten Lines in den öffentlichen Repositories.

## Projektstruktur

```text
smartys-player/
├── webos/           # LG webOS
├── tizen/           # Samsung Tizen
├── firetv/          # Android TV / Fire TV
├── desktop/         # Windows und Linux (Kotlin, Compose)
├── android-phone/   # Android Smartphone
├── ios/             # iOS (SwiftUI)
├── enigma2/         # Enigma2-Plugin
├── backend/         # Metadaten- und Projekt-Backend
├── website/         # player.smartys.tech
├── shared/          # Gemeinsame Spezifikationen/Logik
├── demo/            # Fiktive Demo-Daten
├── marketing/       # Demo-Screenshots und Video-Material
└── docs/            # Dokumentation und Wiki-Quellen
```

## Entwicklung und Mitwirken

- **[Builds, Tests und CI](https://github.com/smartonaut/smartys-player/wiki/Development)**
- **[Issues und Fehlerberichte](https://github.com/smartonaut/smartys-player/issues)**
- **[Projektbeschreibung und Linkmaterial](https://github.com/smartonaut/smartys-player/wiki/Projekt-und-Material)**

Bitte keine Zugangsdaten, privaten Provider-Adressen, realen Gerätekennungen oder Signaturdateien in Commits und Issues. Öffentlich gehören nur Clean-Code, Demo-Modus und eindeutig lokale Dummy-Daten ins Repository.

## Lizenz

MIT — siehe [LICENSE](LICENSE).
