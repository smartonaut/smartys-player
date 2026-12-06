# FAQ

## Startet die App nicht auf meinem LG?
1. Developer Mode aktiv und gestartet
2. Passphrase im Brain prüfen
3. App per `ares-install` installieren, danach `systemctl restart webapp-mgr` auf dem TV

## EPG lädt nicht
1. XMLTV-URL testen (curl)
2. Fallback auf Provider-EPG aktivieren
3. EPG-Cache löschen

## Bild bleibt schwarz (webOS)
- Neustart des TV
- Falls im Demo-Modus: Demo-Modus deaktivieren, App neu starten

## Woher kommt die Demo-App?
Im Demo-Modus laufen fiktive Inhalte, ohne echtes Backend. Perfekt für Screenshots und Tests.
