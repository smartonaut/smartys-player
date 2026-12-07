# Installation

Wähle zuerst dein Gerät. Die Anleitungen unterscheiden ausdrücklich zwischen einer **Installation als Nutzer** und einem **Build aus dem Quellcode**.

| Gerät | Einfachster Weg | Ausführliche Anleitung |
|---|---|---|
| **Amazon Fire TV / Android TV** | APK direkt oder über die Downloader-App; kein PC zwingend nötig | [Fire TV / Android TV](Installation-FireTV) · [Nutzeranleitung](Installation-FireTV-Nutzer) |
| **LG webOS** | IPK über den LG Developer Mode und `ares-install` | [LG webOS](Installation-webOS) |
| **Samsung Tizen** | signiertes WGT über den Developer Mode | [Samsung Tizen](Installation-Tizen) |
| **Windows 10/11** | fertiges MSI; kein JDK erforderlich | [Windows](Installation-Desktop-Windows) |
| **Linux** | fertiges DEB oder RPM; keine separate VLC-/mpv-Installation erforderlich | [Linux](Installation-Desktop-Linux) |
| **Android Smartphone** | Handy-APK von der Produktseite | [Android und iOS](Installation-Mobile) |
| **iPhone / iPad** | unsignierte IPA lokal mit der eigenen Apple-ID signieren und sideloaden | [Android und iOS](Installation-Mobile) |
| **Enigma2** | IPK auf der Box installieren | [Downloadbereich Enigma2](https://player.smartys.tech/#enigma2) |

## Vor der Installation

- Lade Pakete nur über **[player.smartys.tech](https://player.smartys.tech/)**, die verlinkten GitHub-Releases oder dieses Wiki.
- Prüfe bei Desktop-Paketen optional die mitgelieferte `SHA256SUMS.txt`.
- Ein Update sollte **über die vorhandene App** installiert werden. Deinstallationen können Player-ID, Favoriten und Einstellungen löschen.
- Für den ersten Funktionstest ist keine Playlist nötig: siehe **[Demo-Modus](Demo-Modus)**.

## Nach der Installation

- **Eigene Inhalte:** Gerät im [Smartys Panel](https://panel.smartys.tech/) koppeln und eine eigene Playlist hinterlegen.
- **Kein EPG bei einzelnen Sendern:** [EPG und Senderzuordnung](EPG) lesen.
- **Fehler:** Plattform, App-Version, genaue Meldung und bereits getestete Schritte im [Forum](https://forum.smartys.tech/) oder als [GitHub-Issue](https://github.com/smartonaut/smartys-player/issues/new) angeben — niemals Passwörter oder komplette Playlist-URLs veröffentlichen.
