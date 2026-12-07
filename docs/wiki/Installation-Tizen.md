# Installation — Samsung Tizen (Schritt für Schritt)

## Voraussetzungen

- Samsung TV mit Tizen (2017+, alle aktuellen Modelle)
- Samsung Konto auf dem TV
- PC im selben Netz mit Tizen Studio (CLI: `tizen`, Device-Tool: `sdb`)
- WGT-Paket aus Releases

## 1. Developer Mode auf dem TV

1. **Apps**-Menü öffnen → auf **APPS** drücken, die Nummern **1 2 3 4 5** schnell nacheinander (**12345**)
2. Dialog „Developer Mode" erscheint → **On** und TV-**IP** des Entwickler-PC eintragen
3. TV **neustarten**

## 2. Zertifikate (einmalig, im Tizen Studio)

Side-Load auf Tizen braucht ein **Author-Certificate** mit der TV-**DUID**:

1. Tizen Studio → **Certificate Manager**
2. Neues Samsung-Zertifikat erstellen (wird online gegen Samsung bestätigt)
3. TV verbinden im **Device Manager** → **DUID** kopieren
4. Zertifikat öffnen und DUID als **Distribution-Ziel-DUID** hinzufügen

## 3. TV verbinden

```bash
sdb connect 192.0.2.10
sdb devices       # sollte den TV anzeigen
```

Falls TV-IP wechselt: `sdb disconnect` + neu verbinden.

## 4. WGT installieren

Die aktuelle **WGT 1.5.207** von [player.smartys.tech](https://player.smartys.tech/download/player_tizen) laden und für das Zielgerät signieren:

```bash
tizen install -n SmartysIPTV.wgt -t <DEVICE-NAME-ODER-IP>
```

App starten:
```bash
tizen run -n SmartysIPT.SmartysIPTV -t <DEVICE>
```

(Die App-ID der Tizen-Version ist `SmartysIPT.SmartysIPTV`.)

## Troubleshooting

| Fehler | Ursache | Lösung |
|--------|---------|--------|
| `installation failed` | Zertifikat passt nicht | Author-Cert mit TV-DUID erzeugen (Schritt 2), Distribution-Cert nötig |
| TV verschwindet aus `sdb devices` | Netzwerk-/IP-Wechsel | `sdb disconnect` → `sdb connect < neue IP >` |
| „Install failed, reason 9" | Kein Developer Mode | Apps-Menü + 12345 nochmal, TV neustarten |
| App nach TV-Update weg | Normal | WGT erneut per `tizen install` laden |
