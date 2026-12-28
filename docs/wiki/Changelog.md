# Changelog

## Aktuelle Versionen (Stand 23.12.2026)

Alle Plattformen auf einen gemeinsamen Funktionsstand gebracht. Die ausführliche
Historie steht in der [CHANGELOG.md des Repos](https://github.com/smartonaut/smartys-player/blob/main/CHANGELOG.md).

| Plattform | Version | Details |
|-----------|---------|---------|
| Linux Desktop (deb/rpm) | **2.4.3** | [desktop/CHANGELOG.md](https://github.com/smartonaut/smartys-player/blob/main/desktop/CHANGELOG.md) |
| Windows Desktop (.msi) | **2.4.2** | [desktop/CHANGELOG.md](https://github.com/smartonaut/smartys-player/blob/main/desktop/CHANGELOG.md) |
| LG webOS | **1.6.12** | [webos/CHANGELOG.md](https://github.com/smartonaut/smartys-player/blob/main/webos/CHANGELOG.md) |
| Samsung Tizen | **1.5.216** | [tizen/CHANGELOG.md](https://github.com/smartonaut/smartys-player/blob/main/tizen/CHANGELOG.md) |
| Android TV / FireTV | **0.8.58** (Build 77) | [firetv/CHANGELOG.md](https://github.com/smartonaut/smartys-player/blob/main/firetv/CHANGELOG.md) |
| Enigma2 | **0.5.45** | [enigma2/CHANGELOG.md](https://github.com/smartonaut/smartys-player/blob/main/enigma2/CHANGELOG.md) |
| iOS | private Beta | — |
| Android handy | **0.8.10** | — |
| Fire TV Lite (alte Sticks) | **0.1.19** | — |

**Funktionen des gemeinsamen Stands:**
- **Panel-EPG-Fallback überall:** fehlende Sender (VOX, sixx, 3sat, arte …) kommen aus `panel.smartys.tech/epg/DE.xml`, auch wenn der Provider EPG liefert — Provider-Daten haben Vorrang
- **EPG-Backup-Kette:** Provider-EPG → Panel-XML → Rytec (Enigma2), streamend geparst
- **Desktop-Linux:** nur noch Linux-libVLC/libmpv im Paket; **Windows-MSI:** nur Windows-Binaries
- **Enigma2-Infobar wie im webOS/Tizen:** Senderlogo, Uhrzeit/ Auflösung, EPG + ProgressBar, Auto-Hide
- **„Cache & Logos leeren"** (Enigma2) als neuer Einstellungspunkt

---

## Downloads und Detaildokumentation

- **[Aktuelle Pakete und direkte Downloadlinks](Home#aktuelle-pakete)**
- **[Desktop-Release 2.4.2 mit DEB/RPM/MSI](https://github.com/smartonaut/smartys-iptv-desktop/releases/tag/v2.4.2)**
- **[Installation nach Plattform](Installation)**
- **[Entwicklung und CI](Development)**

## Meilensteine (Historie)

- **webOS/Tizen 1.5.x** — Reife App mit EPG-Fallback, Mehrsprachig, Kamera-Wall, Demo-Modus, Elternkontrolle
- **FireTV 0.8.x** — Raster-Modus, MENU-Taste, Netflix-Vorschau, Mini-Vorschau-Kachel
- **Desktop 2.4.x** — MPV-D3D11 unter Windows, Panel-EPG-Fallback, Engine-Separation — Ziel: **VLC-Ersatz**
- **Enigma2 0.5.x** — SF8008/VU+-Portierung mit webOS/ Tizen-ähnlicher Infobar
- **iOS** — SwiftUI + AVPlayer, private Beta
- **Android Handy** — Portierung in Vorbereitung
