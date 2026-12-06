import Foundation

/// Zusatzbewertungen von OMDb: IMDb, Rotten Tomatoes, Metacritic.
///
/// Läuft über das eigene Backend (`/api/v1/ratings/<imdb_id>`), damit der
/// OMDb-Key nicht in der App landet. Bei fehlendem Key antwortet das Backend
/// mit 503 — dann bleibt die Zeile einfach weg, statt einen Fehler zu zeigen.
struct OmdbRatings: Decodable {
    let imdb: String?
    let imdb_stimmen: String?
    let rotten_tomatoes: String?
    let metacritic: String?
    let metascore: String?

    var hatWerte: Bool {
        imdb != nil || rotten_tomatoes != nil || metacritic != nil || metascore != nil
    }
}

@MainActor
final class RatingsService: ObservableObject {
    private let base = "https://panel.smartys.tech/api/v1/ratings/"
    private var cache: [String: OmdbRatings] = [:]
    private var fehlgeschlagen: Set<String> = []

    /// Holt die Bewertungen zu einer IMDb-Kennung (`tt…`). `nil`, wenn keine
    /// Kennung vorliegt, der Dienst nicht konfiguriert ist oder der Titel
    /// unbekannt ist.
    func ratings(imdbId: String?) async -> OmdbRatings? {
        guard let id = imdbId?.trimmingCharacters(in: .whitespaces),
              id.hasPrefix("tt"), id.count > 2 else { return nil }
        if let treffer = cache[id] { return treffer }
        if fehlgeschlagen.contains(id) { return nil }

        guard let url = URL(string: base + id) else { return nil }
        var anfrage = URLRequest(url: url)
        anfrage.timeoutInterval = 8

        do {
            let (daten, antwort) = try await URLSession.shared.data(for: anfrage)
            guard let http = antwort as? HTTPURLResponse, http.statusCode == 200 else {
                // 503 = Key fehlt, 404 = Titel unbekannt: beides nicht wiederholen
                fehlgeschlagen.insert(id)
                return nil
            }
            let werte = try JSONDecoder().decode(OmdbRatings.self, from: daten)
            cache[id] = werte
            return werte
        } catch {
            fehlgeschlagen.insert(id)
            return nil
        }
    }
}
