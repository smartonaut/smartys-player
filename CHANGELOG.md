# Changelog — Smartys Player (alle Plattformen)

Detaillierte Versionlog je Plattform in den Unterordnern.

## Aktuelle Versionen (Stand 06.12.2026 — alle Plattformen auf gemeinsamen Stand gebracht)

| Plattform | Version | Details |
|-----------|---------|---------|
| Linux Desktop (deb/rpm) | **2.4.2** | [desktop/CHANGELOG.md](desktop/CHANGELOG.md) |
| Windows Desktop (.msi) | **2.4.2** | [desktop/CHANGELOG.md](desktop/CHANGELOG.md) |
| LG webOS | **1.5.80** | [webos/CHANGELOG.md](webos/CHANGELOG.md) |
| Samsung Tizen | **1.5.207** | [tizen/CHANGELOG.md](tizen/CHANGELOG.md) |
| Android TV / FireTV | **0.8.53** (Build 72) | [firetv/CHANGELOG.md](firetv/CHANGELOG.md) |
| Enigma2 (Sat/Box, SF8008, VU+) | **0.5.16** | [enigma2/CHANGELOG.md](enigma2/CHANGELOG.md) |
| iOS | private Beta | [ios/CHANGELOG.md](ios/CHANGELOG.md) |
| Android Handy | in Portierung | [Issue #1](https://github.com/smartonaut/smartys-player/issues/1) |

## 06.12.2026 — Gemeinsamer Stand (heutiges Update)

Alle Plattformen wurden heute auf einen Funktionsstand gebracht:

- **Panel-EPG-Fallback überall:** Fehlende Sender einzelner Provider werden aus `panel.smartys.tech/epg/DE.xml` ergänzt (VOX, sixx, 3sat, arte etc.) — auch wenn der Provider selbst EPG liefert; Provider-Daten behalten Vorrang
- **EPG-Backup-Kette:** Provider-EPG → Panel-XML → Rytec (Enigma2), streamend geparst ohne RAM-Blowup
- **Desktop-Engine-Separation:** Linux-Pakete nur noch Linux-libVLC/libmpv, Windows-MSI nur Windows-Binaries (keine Fremd-Binaries mehr mitgeschleppt)
- **Enigma2-Infobar wie webOS/Tizen:** Senderlogo links, Uhrzeit/OSD-Auflösung, EPG + ProgressBar, Auto-Hide 5 s
- **Cache leeren** (Enigma2): Neuer Einstiegspunkt „Cache & Logos leeren"

Detail je Plattform in den Unterordner-Changelogs.

## Ältere Versionen

Je Plattform in den Unterordnern — jeweils neueste Einträge oben.
