# EPG und Senderzuordnung

Smartys Player verwendet XMLTV-Programmdaten. Aktuelle Versionen behandeln das eigene Panel als **Ergänzung**, nicht nur als Notfall für einen komplett leeren Provider.

## Reihenfolge

1. **Provider-XMLTV** der eigenen Playlist.
2. Je nach Plattform ein optionaler **eigener XMLTV-Link**.
3. **`https://panel.smartys.tech/epg/DE.xml`** als ergänzendes Panel-EPG.
4. Plattformspezifische Zusatzquellen nur, wenn sie tatsächlich aktiviert und verfügbar sind.

Vorhandene Provider-Daten haben Vorrang. Das Panel ersetzt sie nicht pauschal, sondern liefert Programm für Sender, für die der Provider keine verwertbaren Einträge besitzt. Ein Fehler beim Panel-Download darf bereits geladene Provider-Daten nicht löschen.

## Wie ein Sender zugeordnet wird

- exakte XMLTV-`channel-id`, sofern vorhanden und mit Daten gefüllt,
- normalisierter Sendername beziehungsweise `display-name`,
- belegte Aliasse bei Namensvarianten.

Bei der Normalisierung werden unter anderem Länderpräfixe und Qualitätszusätze wie `DE -`, `[DE]`, `HD`, `FHD` oder `UHD` berücksichtigt. Beispiele für belegte Aliasse:

- `ARD` → `Das Erste`
- `Sky Cinema Premieren` → `Sky Cinema Premiere`
- `Deluxe Musik` → `Deluxe Music`

## Wenn einzelne Sender leer bleiben

1. Die aktuelle Paketversion auf der **[Wiki-Startseite](Home)** prüfen.
2. **EPG aktualisieren** ausführen. Falls weiterhin alte Daten erscheinen: **Cache & Logos leeren** und das EPG neu laden.
3. Nach dem Laden kurz warten. Liste, OSD und EPG-Raster werden asynchron aktualisiert.
4. Den exakten Namen aus der Senderliste notieren und mit dem Panel-Eintrag vergleichen.
5. Fehlt dort der Kanal vollständig, ist das ein Datenquellenproblem. Es wird bewusst **kein falsches Programm** eines ähnlich benannten Senders untergeschoben.

## Fehler melden

Im [Forum](https://forum.smartys.tech/) oder per [GitHub-Issue](https://github.com/smartonaut/smartys-player/issues/new) angeben:

- Plattform und App-Version,
- exakter Sendername,
- ob Provider-EPG grundsätzlich funktioniert,
- ob nach „EPG aktualisieren“ andere Sender erscheinen,
- Zeitpunkt des Tests.

Keine komplette XMLTV-URL mit Benutzername/Passwort und keine privaten Zugangsdaten veröffentlichen.

**Weiter:** [FAQ](FAQ) · [Installation](Installation) · [Changelog](Changelog)
