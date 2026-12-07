# Installation — Windows

## Als Nutzer installieren

1. **[SmartysIPTV-2.4.2.msi](https://github.com/smartonaut/smartys-iptv-desktop/releases/download/v2.4.2/SmartysIPTV-2.4.2.msi)** herunterladen.
2. Optional die Datei gegen `SHA256SUMS.txt` im [Release v2.4.2](https://github.com/smartonaut/smartys-iptv-desktop/releases/tag/v2.4.2) prüfen:

   ```powershell
   Get-FileHash .\SmartysIPTV-2.4.2.msi -Algorithm SHA256
   ```

3. Das MSI doppelklicken und den Installationsassistenten durchlaufen.
4. Smartys IPTV über das Startmenü öffnen.
5. Zuerst den [Demo-Modus](Demo-Modus) testen oder das Gerät über das [Panel](https://panel.smartys.tech/) koppeln.

**Kein JDK und keine separate Installation von VLC oder mpv erforderlich.** Das Paket enthält ausschließlich die Windows-Engines.

### Hinweis zu SmartScreen

Das MSI ist derzeit nicht kommerziell codesigniert. Windows kann deshalb „Unbekannter Herausgeber“ oder einen SmartScreen-Hinweis anzeigen. Nur fortsetzen, wenn die Datei vom oben verlinkten offiziellen Release stammt und die Prüfsumme passt.

### Update

Die neue MSI über die bestehende Installation ausführen. Nicht vorher deinstallieren, solange Paket-ID und Signatur unverändert sind; dadurch bleiben Einstellungen eher erhalten.

## Aus dem Quellcode bauen

### Voraussetzungen

- Windows x64,
- Git,
- **JDK 17**, beispielsweise [Temurin 17](https://adoptium.net/temurin/releases/?version=17),
- [WiX Toolset](https://wixtoolset.org/) für das MSI,
- die nativen Windows-Assets, die der CI-Workflow automatisch aus dem v2.2.8-Release lädt.

PowerShell im Verzeichnis `desktop` des Hauptrepositorys:

```powershell
java -version
.\gradlew.bat :desktop:jvmTest :desktop:packageMsi --console=plain
```

Ergebnis:

```text
desktop\build\compose\binaries\main\msi\SmartysIPTV-2.4.2.msi
```

Der Paketbau bricht absichtlich ab, wenn Windows-Engines fehlen oder versehentlich Linux-Engines im Paket liegen würden.

## Fehlersuche

| Problem | Prüfung / Lösung |
|---|---|
| `JAVA_HOME` fehlt beim Build | JDK 17 installieren, `JAVA_HOME` setzen, PowerShell neu öffnen |
| MSI-Bau findet WiX nicht | WiX installieren und Umgebung/PATH neu laden |
| Windows warnt vor dem Installer | Quelle und SHA-256 prüfen; Hinweis nicht blind bei fremden Mirrors bestätigen |
| Einzelne Sender ohne EPG | [EPG-Anleitung](EPG) und aktuelle Version 2.4.2 prüfen |
| Wiedergabeproblem | Demo und zweite verfügbare Engine testen; dann im [Forum](https://forum.smartys.tech/) melden |

**Weiter:** [Desktop-Übersicht](Installation-Desktop) · [Development](Development) · [FAQ](FAQ)
