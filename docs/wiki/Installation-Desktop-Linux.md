# Installation — Linux

## Fertiges Paket installieren

### Debian, Ubuntu und Linux Mint x64

1. **[smartysiptv_2.4.2-1_amd64.deb](https://github.com/smartonaut/smartys-iptv-desktop/releases/download/v2.4.2/smartysiptv_2.4.2-1_amd64.deb)** laden.
2. Im Downloadverzeichnis installieren:

   ```bash
   sudo apt install ./smartysiptv_2.4.2-1_amd64.deb
   ```

3. Über das Startmenü oder mit `smartysiptv` starten.

### Fedora, RHEL und openSUSE x64

1. **[smartysiptv-2.4.2-1.x86_64.rpm](https://github.com/smartonaut/smartys-iptv-desktop/releases/download/v2.4.2/smartysiptv-2.4.2-1.x86_64.rpm)** laden.
2. Installieren:

   ```bash
   sudo dnf install ./smartysiptv-2.4.2-1.x86_64.rpm
   ```

   Auf Systemen mit `zypper` entsprechend:

   ```bash
   sudo zypper install ./smartysiptv-2.4.2-1.x86_64.rpm
   ```

### Integrität prüfen

Im [Release v2.4.2](https://github.com/smartonaut/smartys-iptv-desktop/releases/tag/v2.4.2) liegt `SHA256SUMS.txt`:

```bash
sha256sum -c SHA256SUMS.txt
```

Die DEB-/RPM-Pakete enthalten nur Linux-libVLC/libmpv und ihre Laufzeitumgebung. Eine separate Engine-Installation ist nicht nötig.

## Aus dem Quellcode bauen

Benötigt werden Git und JDK 17. Für den Paketbau müssen zusätzlich die nativen Linux-Assets vorhanden sein; die CI lädt sie automatisch aus dem bekannten Native-Asset-Release.

```bash
git clone https://github.com/smartonaut/smartys-player.git
cd smartys-player/desktop
./gradlew :desktop:jvmTest --console=plain
```

Nach Bereitstellung der nativen Assets:

```bash
./gradlew :desktop:packageDeb :desktop:packageRpm --console=plain
```

Ausgabe:

```text
desktop/build/compose/binaries/main/deb/
desktop/build/compose/binaries/main/rpm/
```

## Fehlersuche

| Problem | Prüfung / Lösung |
|---|---|
| Paket wird nicht gefunden | Dateiname exakt übernehmen und im Downloadverzeichnis arbeiten |
| Java-Version beim Build falsch | `java -version` muss 17.x zeigen |
| Build meldet fehlende native Engines | Native-Assets wie im CI-Workflow bereitstellen; die Prüfung nicht umgehen |
| Fenster-/Grafikproblem unter Wayland | Zum Vergleich in einer X11-Sitzung testen und Sitzungsart im Fehlerbericht nennen |
| EPG fehlt nur bei einzelnen Sendern | [EPG und Cache](EPG) durchgehen und Version 2.4.2 bestätigen |

**Hinweis:** Es gibt derzeit kein offizielles macOS-Paket. Die frühere Seite „Linux + macOS“ war in diesem Punkt falsch.

**Weiter:** [Desktop-Übersicht](Installation-Desktop) · [Development](Development) · [FAQ](FAQ)
