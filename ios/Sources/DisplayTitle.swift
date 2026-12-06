import Foundation

/// Gemeinsame Anzeige-Regeln fuer Sender- und Kanalnamen.
///
/// Exakt dieselbe Prefix-Logik wie webOS/Tizen/Enigma2: internationale
/// Laender-Tags werden entfernt, nicht nur ein festes "DE". Die Originaldaten
/// bleiben unveraendert und stehen weiterhin fuer EPG-Matching und Suche zur
/// Verfuegung.
enum DisplayTitle {
    static func clean(_ raw: String?) -> String {
        guard let raw else { return "" }
        var value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let original = value
        var previous = ""
        while previous != value {
            previous = value
            // [DE], (TR), |UK|, aber auch [4K]/[FHD] usw.
            value = replacing(
                #"^(?:\[[^\]]{1,10}\]|\([^\)]{1,10}\)|\|[^\|]{1,10}\|)\s*"#,
                in: value)
            // DE -, TR :, UK |, USA / usw.
            value = replacing(#"^[A-Za-z]{2,4}\s*[-:|/•~]\s*"#, in: value)
            // DE-RTL, aber nicht DELAY oder aehnliche echte Wortanfaenge.
            value = replacing(#"^[A-Za-z]{2}-(?!([A-Za-z]{3,}\b))"#, in: value)
        }
        return value.isEmpty ? original : value
    }

    private static func replacing(_ pattern: String, in value: String) -> String {
        value.replacingOccurrences(
            of: pattern,
            with: "",
            options: [.regularExpression, .caseInsensitive],
            range: value.startIndex..<value.endIndex)
    }
}
