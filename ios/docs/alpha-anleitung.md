# Smartys Player für iPhone & iPad — Alpha-Test

**Status: Alpha.** Die App läuft, verbindet sich mit deiner Line und spielt Live-TV,
Filme und Serien ab. Sie ist noch nicht fertig — mit Fehlern ist zu rechnen.
Wir suchen Tester, die sie auf echten Geräten ausprobieren und uns sagen, was kaputt ist.

---

## Was die App schon kann

- **Live-TV** mit deiner Xtream-Line: Senderliste, Gruppen, Favoriten, Suche
- **Umschalten ohne Scrollen**: Sender nach Nummer oder Name sortieren,
  nach Gruppe gruppieren, Gruppen ausblenden und in eigener Reihenfolge anordnen
- **Programm (EPG)**: „Jetzt / Danach" in jeder Senderzeile, dazu ein
  Programm-Raster über 6 Stunden — und **Erinnerungen** per Glocke im Player
- **Filme und Serien** mit Beschreibung, Laufzeit, Genre und **Bewertungen**
  (TMDB, IMDb, Rotten Tomatoes, Metacritic)
- **Wiedergabe fast aller Formate**: MKV, TS, AVI inklusive AC3-Ton; Live-TV
  läuft über den System-Player, Filme über VLCKit
- **Player-Bedienung**: Laufzeitbalken, ±15 s, Bildanpassung, Tonspur- und
  Untertitelwahl
- **Abspann-Sprung**: bei Serien erkennt die App den Abspann und bietet die
  nächste Folge an, statt sie dich zu Ende schauen zu lassen
- **Offline**: Filme, einzelne Folgen und **ganze Staffeln** aufs Gerät laden,
  mit Speicheranzeige und Aufräumfunktion
- **Weiterschauen**: Filme und Folgen merken sich die Stelle, an der du aufgehört hast
- **Trailer** zu Filmen, wenn der Anbieter einen hinterlegt hat
- **Kindersicherung**: PIN, einzelne Sender sperren, FSK-18-Erkennung
- **Profile**: mehrere Zuschauer, jedes mit eigener Line
- **Aufnahme** eines laufenden Senders (siehe Einschränkungen)

## Was noch nicht geht

- **Keine Aufnahme im Hintergrund.** iOS erlaubt das nicht. Aufgenommen wird nur,
  solange die App im Vordergrund läuft.
- **Kein Timeshift**, keine Timer-Aufnahmen.
- Die Aufnahme funktioniert nur, wenn die Line einen mitschnittfähigen
  HLS-Stream liefert. Bei manchen Anbietern kommt statt einer Datei eine Meldung.
- **Kein App Store.** Die App wird direkt aufs Gerät installiert und muss alle
  **7 Tage** neu signiert werden (siehe unten).

---

## Voraussetzungen

| Was | Details |
|---|---|
| Gerät | iPhone oder iPad ab **iOS 16** |
| Rechner | Windows 10/11 oder Linux — **kein Mac nötig** |
| Kabel | USB-Datenkabel (kein reines Ladekabel) |
| Apple-ID | eine **kostenlose** Apple-ID genügt, keine 99 $ |
| Zugang | deine eigene Smartys-Line (Server, Benutzer, Passwort) |

---

## Installation — Schritt für Schritt

### 1. iLoader auf den Rechner holen

iLoader signiert die App mit deiner Apple-ID und schiebt sie aufs Gerät.
Kostenlos, quelloffen, für Windows und Linux.

- **Windows:** `iloader-windows-x64.msi` von <https://github.com/nab138/iloader/releases/latest>
- **Linux:** `iloader-linux-amd64.deb` von derselben Seite

Unter Windows muss zusätzlich der Apple-Gerätetreiber installiert sein
(**Apple Mobile Device Support**). Ohne ihn sieht iLoader das iPhone nicht.
Unter Linux muss `usbmuxd` laufen (`sudo systemctl start usbmuxd`).

### 2. IPA herunterladen

Die aktuelle Testversion liegt hier:

```
https://player.smartys.tech/ipa/SmartysPlayer-alpha.ipa
```

Auf dem Rechner speichern — **nicht** auf dem iPhone. Die Datei muss durch
iLoader, nicht durch iTunes oder die Dateien-App.

### 3. iPhone/iPad anschließen und vertrauen

1. Gerät per USB anstecken und **entsperren**.
2. Auf dem Gerät erscheint „Diesem Computer vertrauen?" → **Vertrauen**.
3. Der Code am Gerät muss eingegeben werden.

### 4. Entwicklermodus einschalten (nur beim ersten Mal)

**Einstellungen → Datenschutz & Sicherheit → Entwicklermodus → einschalten**

Das Gerät startet neu und fragt nach dem Neustart noch einmal nach dem
Entsperrcode. Ohne diesen Schalter startet keine selbst signierte App.

Fehlt der Menüpunkt? Dann ist das Gerät noch nie mit einem Entwickler-Tool
verbunden worden — iLoader einmal starten, dann taucht er auf.

### 5. In iLoader installieren

1. iLoader starten.
2. Mit der **Apple-ID anmelden** (die Zugangsdaten tippst du dort selbst ein,
   sie gehen niemanden etwas an).
3. Oben das **Gerät auswählen** — bei mehreren Geräten das richtige!
4. **IPA importieren** → die heruntergeladene Datei wählen.
5. **Install** drücken und warten.

### 6. Profil vertrauen

Auf dem Gerät: **Einstellungen → Allgemein → VPN & Geräteverwaltung →
Entwicklerprofil → „… vertrauen"**.

Danach lässt sich die App starten.

### 7. Line einkoppeln

Die App startet mit dem Kopplungs-Bildschirm. Dort wird deine Line eingespielt —
entweder automatisch über den Panel-Link oder per Eingabe. Wenn etwas nicht
klappt: Screenshot machen und im Forum posten (ohne Passwort!).

---

## Nach 7 Tagen: neu signieren

Kostenlose Apple-IDs bekommen nur 7 Tage gültige Profile. Danach startet die
App nicht mehr (sie stürzt beim Öffnen ab oder meldet ein ungültiges Profil).

**Das ist normal und kein Fehler der App.** Einfach dieselbe IPA noch einmal
durch iLoader schicken. Deine Einstellungen, Favoriten und Positionen bleiben
erhalten, solange die App-ID gleich bleibt.

---

## Was wir von Testern brauchen

Bitte in **diesem Forum** posten, mit diesen Angaben:

1. **Gerät und iOS-Version** (Einstellungen → Allgemein → Info)
2. **Was du gemacht hast** und was passiert ist
3. **Screenshot** oder Bildschirmaufnahme, wenn es sichtbar ist
4. Bei Abstürzen: den Moment davor

Besonders interessiert uns:

- Läuft die Installation auf deinem Gerät durch, oder hakt iLoader?
- Wie schnell ist die Senderliste bei deiner Line? (bei 8.000 Sendern?)
- Wie lange dauert der **erste** EPG-Lauf? (der lädt eine große Datei)
- Klappt das Umschalten auf Fullscreen, AirPlay, Picture-in-Picture?
- Ton und Bild synchron? Auch nach 30 Minuten?
- Was fehlt dir im Vergleich zur Android-App oder zum Desktop-Player?

---

## Regeln für Screenshots

**Verdecke Serveradresse, Benutzername und Passwort.** Screenshots landen
öffentlich im Forum. Wenn deine Line sichtbar ist, gilt sie als verbrannt.
Lieber ein Foto vom Bildschirm mit abgedecktem Bereich als ein sauberer
Screenshot mit Zugangsdaten.

---

## Bekannte Punkte, an denen es noch hakt

Diese Liste wächst mit euren Rückmeldungen:

- Der erste EPG-Lauf dauert je nach Line spürbar lange (große XMLTV-Datei).
  Bis dahin zeigt die Senderliste nur Nummern, kein „Jetzt/Danach".
- Aufnahme startet nur bei mitschnittfähigen Streams.
- Sehr große Gruppen (mehrere hundert Sender) rendern beim Scrollen ruckelig.

---

*Smartys Player — unser Player, deine Lines.*
