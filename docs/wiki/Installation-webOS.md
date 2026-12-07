# Installation — LG webOS (Schritt für Schritt)

## Voraussetzungen

- LG TV mit webOS (alle aktuellen Modelle)
- LG Account auf dem TV eingerichtet
- Entwickler-Rechner (Windows/macOS/Linux) im selben Netz
- webOS CLI Tools (`ares-cli`, auch als `webos-tools` bekannt)

## 1. Developer Mode auf dem TV aktivieren

1. **LG Content Store** öffnen → „**Developer Mode**" App suchen und **installieren**
2. App starten → mit dem LG-Developer-Konto anmelden
3. **Developer Mode aktivieren** (Taste)
4. TV**neustarten** wenn gefordert
5. Nach Neustart: Developer-App wieder öffnen → **„Developer Mode“** ist aktiv und die **Passphrase** wird angezeigt

!!! note
    Der Developer Mode ist **befristet**. Restlaufzeit in der Developer-Mode-App prüfen und rechtzeitig verlängern. Nach Ablauf können Entwickler-Apps entfernt werden und müssen anschließend erneut installiert werden.

## 2. CLI-Tools installieren (Entwicklerrechner)

```bash
npm install -g @webos-tools/cli
```

Prüfen:
```bash
ares --version
```

## 3. TV als Zielgerät konfigurieren

```bash
ares-setup-device --listfull
```

Neues Gerät hinzufügen (IP + Passphrase anpassen):
```bash
ares-setup-device --add tv --host 192.0.2.10 --port 22 --username root --password <PASSPHRASE> --mode dev
```

Alternativ in `~/.webos/ose/novacom-devices.json` manuell eintragen.

!!! warning
    Dropbear auf webOS 6.5.3 redet nur **SSH-RSA**. Falls du SSH manuell testest:
    `ssh -o HostKeyAlgorithms=ssh-rsa root@<TV-IP>` — sonst „Connection closed".
    Keys als ED25519 werden **nicht** akzeptiert.

## 4. IPK installieren

Die aktuelle **IPK 1.5.80** von [player.smartys.tech](https://player.smartys.tech/download/player_webos) laden und:

```bash
ares-install --device tv com.smartys.tech_1.5.80_all.ipk
```

Danach prüfen:
```bash
ares-list --device tv
```

## 5. App starten

Im TV-Menü (Launcher) — oder via CLI:
```bash
ares-launch --device tv com.smartys.tech
```

## Troubleshooting

| Fehler | Ursache | Lösung |
|--------|---------|--------|
| „unsupported key format" bei ares | SSH-Key-Format | RSA-Key nutzen, nicht ED25519 |
| „Connection closed" bei ssh | SSH-Algorithmus | `-o HostKeyAlgorithms=ssh-rsa` |
| „not exist" beim Start | App nicht registriert | `appinstalld` nicht neu starten, TV rebooten |
| Dev-Mode-App fehlt nach Update | LG-Update hat sie weggeräumt | Content Store → App neu installieren, Passphrase bleibt gleich |
| App nach 1000h weg | Dev-Mode-Limit | Dev-Mode-App neu öffnen + alle Apps neu installieren |
