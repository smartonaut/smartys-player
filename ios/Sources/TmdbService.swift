import Foundation

/// Film-Metadaten (Beschreibung, Genres, Laufzeit, Backdrop) von TMDB.
///
/// Vorbild: `TmdbMeta.kt`. Wichtig: KEIN API-Key im Client — die Anfrage
/// läuft über das eigene Backend (`panel.smartys.tech/api/v1/tmdb/movie/<id>`),
/// der Key bleibt dort in der Umgebung. Antworten werden im Speicher
/// zwischengespeichert, damit eine Filmliste nicht N Requests auslöst.
struct TmdbMovie: Decodable {
    struct Genre: Decodable {
        let name: String?
    }
    let overview: String?
    let runtime: Int?
    let tagline: String?
    let backdrop_path: String?
    let poster_path: String?
    let genres: [Genre]?
    /// Nutzerbewertung von TMDB (0…10) samt Stimmenzahl.
    let vote_average: Double?
    let vote_count: Int?
    /// IMDb-Kennung (tt…), kommt in der TMDB-Antwort mit.
    let imdb_id: String?

    var imdbURL: URL? {
        guard let id = imdb_id, id.hasPrefix("tt") else { return nil }
        return URL(string: "https://www.imdb.com/title/\(id)/")
    }

    var bewertung: Double? {
        guard let wert = vote_average, wert > 0 else { return nil }
        return wert
    }

    /// „8,4" — eine Nachkommastelle, deutsches Komma.
    var bewertungText: String? {
        guard let wert = bewertung else { return nil }
        return String(format: "%.1f", wert).replacingOccurrences(of: ".", with: ",")
    }

    /// „8,4 von 10 · 38.412 Stimmen"
    var bewertungLang: String? {
        guard let kurz = bewertungText else { return nil }
        guard let anzahl = vote_count, anzahl > 0 else { return "\(kurz) von 10" }
        let f = NumberFormatter()
        f.numberStyle = .decimal
        let stimmen = f.string(from: NSNumber(value: anzahl)) ?? "\(anzahl)"
        return "\(kurz) von 10 · \(stimmen) Stimmen"
    }

    var genreText: String? {
        let names = (genres ?? []).compactMap { $0.name }.filter { !$0.isEmpty }
        return names.isEmpty ? nil : names.joined(separator: ", ")
    }

    var runtimeText: String? {
        guard let minutes = runtime, minutes > 0 else { return nil }
        let h = minutes / 60, m = minutes % 60
        return h > 0 ? "\(h) h \(m) min" : "\(m) min"
    }

    var backdropURL: URL? {
        guard let path = backdrop_path, !path.isEmpty else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w780\(path)")
    }

    var posterURL: URL? {
        guard let path = poster_path, !path.isEmpty else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w342\(path)")
    }
}

@MainActor
final class TmdbService: ObservableObject {
    private let base = "https://panel.smartys.tech/api/v1/tmdb/movie/"
    private var cache: [String: TmdbMovie] = [:]
    private var failed: Set<String> = []

    /// Metadaten zu einer TMDB-ID. nil = kein Treffer, offline oder keine ID.
    func movie(id: String?) async -> TmdbMovie? {
        guard let raw = id?.trimmingCharacters(in: .whitespaces), !raw.isEmpty else { return nil }
        if let hit = cache[raw] { return hit }
        if failed.contains(raw) { return nil }
        guard let url = URL(string: base + raw) else { return nil }
        do {
            var request = URLRequest(url: url)
            request.timeoutInterval = 6
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                failed.insert(raw)
                return nil
            }
            let movie = try JSONDecoder().decode(TmdbMovie.self, from: data)
            cache[raw] = movie
            return movie
        } catch {
            failed.insert(raw)
            return nil
        }
    }
}
