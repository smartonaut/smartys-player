# Development

## Build-Anleitung je Plattform

### webOS
```bash
cd webos/
./build_ipk.sh
ares-install --device tv com.smartys.tech_*.ipk
```

### Tizen
```bash
cd tizen/
tools/build-wgt.sh
tizen install -n SmartysIPTV.wgt -t <TV-IP>
```

### FireTV / Android TV
```bash
cd firetv/
./gradlew :app:assembleTvRelease
adb install -r app/build/outputs/apk/tv/release/app-tv-release.apk
```

### Desktop
```bash
cd desktop/
./gradlew :desktop:assembleRelease
```

## Struktur
- `shared/` — gemeinsame Logik (Xtream-Client, EPG-Parser)
- `backend/` — Metadaten-Server (TMDB/OMDb)
- `website/` — player.smartys.tech
