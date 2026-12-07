# Distribution und organische Backlinks

Ziel: Smartys Player über passende Kataloge, Stores und redaktionelle Inhalte sichtbar machen. Keine Linkkäufe, kein Kommentar-Spam und keine Verknüpfung mit illegalen IPTV-Angeboten.

## Grundlagen

- Kanonische Website: https://player.smartys.tech/
- Hauptrepository: https://github.com/smartonaut/smartys-player
- Wiki: https://github.com/smartonaut/smartys-player/wiki
- Forum: https://forum.smartys.tech/
- Lizenz: MIT, siehe `LICENSE` im Repository.
- Öffentliches Material: `marketing/` und Wiki-Seite **Projekt-und-Material**.

## Priorität 1 — webOS Homebrew

**Warum:** Sehr hohe thematische Passung; die Regeln erlauben legales IPTV ausdrücklich. Die Aufnahme bringt nicht nur einen Link, sondern einen echten Installationskanal.

**Offizielle Anleitung:** https://www.webosbrew.org/develop/guides/publishing/how-to/

1. Öffentliches webOS-Release mit IPK und `manifest.json` veröffentlichen.
2. Manifest mit `webosbrew-toolbox-gen-manifest` aus der exakten IPK erzeugen; SHA-256 und Größe müssen übereinstimmen.
3. IPK auf einem realen TV aus sauberem Zustand installieren und starten.
4. `webosbrew/apps-repo` forken und `packages/com.smartys.tech.yml` anlegen:
   - `title: Smartys Player`
   - `category: multimedia`
   - `pool: main` bei öffentlichem MIT-Quellcode
   - `manifestUrl` auf `releases/latest/download/...manifest.json`
   - Icon über eine stabile HTTPS-URL
   - Beschreibung mit legalem Demo-Modus und Link zur webOS-Installationsseite
5. Pull Request gegen `webosbrew/apps-repo` öffnen und Review-Anmerkungen abarbeiten.

## Priorität 2 — AlternativeTo

**URL:** https://alternativeto.net/faq/

1. Eigenen Account mit verifizierter E-Mail verwenden.
2. Smartys Player über „Suggest new application“ mit Logo und englischer Beschreibung einreichen.
3. Sachlich passende Alternativen setzen, beispielsweise VLC für die Desktop-Wiedergabe und TiviMate/OTT Navigator für IPTV auf TV-Geräten.
4. Als Linkziel https://player.smartys.tech/ verwenden.
5. Nach Aufnahme Developer-Zugriff beantragen und Versions-/Plattformdaten pflegen.

## Priorität 3 — Windows-Paketmanager

**Ziel:** `winget install Smartys.Player` als zusätzlicher Installationsweg.

1. Stabile MSI-URL aus dem aktuellen Desktop-Release verwenden.
2. Manifest mit `wingetcreate` erzeugen.
3. `winget validate` und eine echte Installation testen.
4. Pull Request gegen https://github.com/microsoft/winget-pkgs stellen.
5. Erst nach erfolgreicher Aufnahme den Winget-Befehl auf Website und Wiki prominent verlinken.

## Priorität 4 — Stores und APK-Kataloge

- **Amazon Appstore / Fire TV:** https://developer.amazon.com/apps-and-games/fire-tv — Entwicklerkonto, Datenschutz, Content-Policy, Demo-Modus und aktuelle APK. Erhöht Vertrauen und organische Auffindbarkeit.
- **Uptodown Developers Console:** https://en.uptodown.com/developers-console — Autorschaft beanspruchen und offizielle APK mit deutscher/englischer Beschreibung einreichen.
- **LG Seller Lounge:** https://webostv.developer.lge.com/distribute/app-ecosystem — langfristiger Ersatz für die aufwendige Sideloading-Installation nach QA.
- **Samsung TV Seller Office:** https://seller.samsungapps.com/tv/ — ebenfalls langfristig nach Vorbereitung der Signatur-/QA-Unterlagen.

## Redaktionelle Inhalte statt reiner Linklisten

Sinnvolle Linkziele sind konkrete Anleitungen und technische Artikel, nicht nur die Homepage:

1. „EPG-Lücken bei XMLTV sauber ergänzen: Provider-Vorrang und Panel-Merge“ — mit technischer Erklärung und Tests.
2. „Smartys Player auf LG webOS installieren“ — verlinkt auf die Wiki-Anleitung und Homebrew-Aufnahme, sobald verfügbar.
3. „IPTV-Player mit Demo-Modus testen“ — zeigt rechtlich saubere Screenshots und Bedienung ohne Lines.
4. „Windows/Linux: IPTV, lokale Medien und EPG in einem Player“ — verlinkt auf Release und Prüfsummen.

Diese Inhalte können nach redaktioneller Prüfung auf dem eigenen Blog, dev.to oder Hashnode erscheinen. Jede Veröffentlichung braucht Substanz, echte Screenshots und klare Angaben; keine mehrfach kopierten Werbetexte.

## Nicht verwenden

- gekaufte Backlink-Pakete oder PBNs,
- Foren-/Kommentar-Spam,
- IPTV-Piraterie-Foren oder Senderabos als Köder,
- unaufgeforderte Massenanfragen,
- Verzeichnisse mit erfundenen Bewertungen oder falschen Store-Behauptungen.

## Messung

Pro Aufnahme notieren: URL, Datum, Status, Zielseite, redaktioneller Ansprechpartner und tatsächliche Veröffentlichung. Erfolg ist eine **live erreichbare Projektseite beziehungsweise Aufnahme**, nicht nur das Absenden eines Formulars. Zugriffe anschließend datensparsam nach Herkunft und Zielseite auswerten.
