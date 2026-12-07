# Entwicklung, Builds und CI

Das Hauptrepository **[smartonaut/smartys-player](https://github.com/smartonaut/smartys-player)** bündelt Plattformcode, Website und Dokumentation. Zusätzlich existieren eigenständige Repositories für Releases und CI.

## Voraussetzungen

| Plattform | Wichtigste Werkzeuge |
|---|---|
| Android TV / Fire TV | JDK 17, Android SDK, Gradle |
| Desktop | JDK 17; für Windows zusätzlich WiX, für RPM zusätzlich RPM-Tools |
| LG webOS | Node.js/npm, `@webos-tools/cli` |
| Samsung Tizen | Tizen Studio, Zertifikatsprofil, Zielgerät im Developer Mode |
| iOS | macOS mit Xcode für den echten iOS-Build; GitHub Actions stellt den Cloud-Build |
| Enigma2 | Python und die jeweilige OpenATV-/Image-Testumgebung |

## Lokale Kernbefehle

### Android TV / Fire TV

```bash
cd firetv
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
gradle :app:testTvDebugUnitTest :app:assembleTvRelease --console=plain
```

Ausgabe: `app/build/outputs/apk/tv/release/app-tv-release.apk`.

Vor einem Geräte-Update die Signatur mit der bisher installierten/veröffentlichten APK vergleichen. Nur bei gleicher Signatur mit `adb install -r` aktualisieren; kein vorschnelles Deinstallieren.

### Desktop

```bash
cd desktop
./gradlew :desktop:jvmTest --console=plain
./gradlew :desktop:packageDeb :desktop:packageRpm --console=plain
```

Windows:

```powershell
cd desktop
.\gradlew.bat :desktop:jvmTest :desktop:packageMsi --console=plain
```

Der CI-Workflow lädt die nativen Engines aus dem Native-Asset-Release und prüft, dass Linux- und Windows-Pakete keine fremden Engines enthalten. Fehlende Assets führen bewusst zu einem Build-Fehler statt zu einem scheinbar vollständigen Paket.

### LG webOS

```bash
cd webos
node --check js/app.js
bash build_ipk.sh
```

Die Regressionstests unter `tools/` können zusätzlich mit einer lokal abgelegten Panel-XML laufen:

```bash
SMARTYS_PANEL_XML=/pfad/zur/DE.xml node tools/test_epg_merge.js
```

### Samsung Tizen

```bash
cd tizen
node --check js/app.js
SMARTYS_PANEL_XML=/pfad/zur/DE.xml node tools/test_epg_merge.js
```

Das WGT aus einem isolierten Staging-Verzeichnis signieren und bauen. Keine Signaturzertifikate, Passwortdateien oder alten WGT-Pakete ins Repository kopieren.

### iOS

Der verbindliche App-Build läuft auf GitHub Actions mit macOS. Foundation-only-Logik kann zusätzlich lokal per XCTest geprüft werden; ein erfolgreicher Linux-Swift-Test ersetzt aber **keinen** iOS-/Simulator-Build.

## Öffentlicher Code: verbindliche Clean-Regel

In öffentlichen Repositories sind ausschließlich erlaubt:

- der legale Demo-Modus,
- eindeutig lokale Dummy-/Testdaten,
- öffentliche Produkt- und Dokumentations-URLs,
- nicht personenbezogene Beispielkonfigurationen.

Nicht veröffentlichen:

- echte Provider- oder Kunden-Lines,
- Zugangsdaten, Tokens, private Schlüssel und Signaturdateien,
- private IPs, interne Hostnamen oder echte Gerätekennungen,
- Screenshots oder Logs mit Playlist-URLs,
- private Arbeits-/Agentenverzeichnisse und Backup-Dateien.

Der Desktop-Workflow enthält zusätzlich `tools/check_public_clean.py` als Pflichtschritt. Ein grüner Scan ersetzt trotzdem nicht die manuelle Prüfung des Diff.

## Fehler und Beiträge

- Reproduzierbare Fehler als [Issue](https://github.com/smartonaut/smartys-player/issues/new) mit Plattform, Version und Schritten melden.
- Plattformspezifische Änderungen mit echten Tests belegen; „kompiliert“ und „auf dem Gerät getestet“ klar unterscheiden.
- Änderungen an EPG-Logik auf Provider-Vorrang, Panel-Ergänzung und Ausfall einer Quelle testen.

**Weiter:** [Changelog](Changelog) · [EPG](EPG) · [Projekt und Material](Projekt-und-Material)
