import Foundation

// MARK: - Zugangsdaten

struct XtreamCreds: Codable, Equatable {
    var host: String        // z. B. http://panel.example.com:8080 (ohne Slash am Ende)
    var username: String
    var password: String

    var normalizedHost: String {
        var h = host.trimmingCharacters(in: .whitespacesAndNewlines)
        if !h.lowercased().hasPrefix("http") { h = "http://" + h }
        while h.hasSuffix("/") { h.removeLast() }
        return h
    }
}

enum CredsStore {
    /// Keychain-Schlüssel (die Line-Zugangsdaten sind Passwörter und gehören
    /// NICHT im Klartext in die UserDefaults).
    private static let key = "xtream.creds.v1"
    /// Alte Klartext-Ablage — wird beim ersten Start migriert und gelöscht.
    private static let legacyKey = "xtream.creds.v1"

    static func load() -> XtreamCreds? {
        if let text = KeychainStore.string(key),
           let data = text.data(using: .utf8),
           let creds = try? JSONDecoder().decode(XtreamCreds.self, from: data) {
            return creds
        }
        // Migration aus der alten UserDefaults-Ablage
        if let data = UserDefaults.standard.data(forKey: legacyKey),
           let creds = try? JSONDecoder().decode(XtreamCreds.self, from: data) {
            save(creds)
            UserDefaults.standard.removeObject(forKey: legacyKey)
            return creds
        }
        return nil
    }

    static func save(_ creds: XtreamCreds) {
        guard let data = try? JSONEncoder().encode(creds),
              let text = String(data: data, encoding: .utf8) else { return }
        KeychainStore.set(text, for: key)
        UserDefaults.standard.removeObject(forKey: legacyKey)
    }

    static func clear() {
        KeychainStore.remove(key)
        UserDefaults.standard.removeObject(forKey: legacyKey)
    }
}

// MARK: - Xtream-Antworten

/// Xtream-Panels sind bei Feldtypen inkonsistent: `stream_id` und `category_id`
/// kommen je nach Hoster als Zahl ODER als String ("12345"). Ein starres
/// `Int`-Decoding lässt dann die komplette Senderliste scheitern.
extension KeyedDecodingContainer {
    func flexInt(_ key: Key) -> Int? {
        if let value = try? decodeIfPresent(Int.self, forKey: key) { return value }
        if let text = try? decodeIfPresent(String.self, forKey: key) {
            if let value = Int(text) { return value }
            if let value = Double(text), value.isFinite { return Int(value) }
            return nil
        }
        if let value = try? decodeIfPresent(Double.self, forKey: key) { return Int(value) }
        return nil
    }

    func flexString(_ key: Key) -> String? {
        if let text = try? decodeIfPresent(String.self, forKey: key), !text.isEmpty { return text }
        if let value = try? decodeIfPresent(Int.self, forKey: key) { return String(value) }
        if let value = try? decodeIfPresent(Double.self, forKey: key) { return String(Int(value)) }
        return nil
    }
}

struct LoginInfo: Decodable {
    struct UserInfo: Decodable {
        let username: String?
        let status: String?
        let auth: Int?
        let exp_date: String?
        let max_connections: String?
        let active_cons: String?
    }
    struct ServerInfo: Decodable {
        let url: String?
        let port: String?
        let https_port: String?
    }
    let user_info: UserInfo?
    let server_info: ServerInfo?
}

struct Category: Decodable, Identifiable, Hashable {
    let category_id: String
    let category_name: String
    let parent_id: String?

    var id: String { category_id }

    enum CodingKeys: String, CodingKey { case category_id, category_name, parent_id }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        category_id = c.flexString(.category_id) ?? ""
        category_name = c.flexString(.category_name) ?? "Ohne Namen"
        parent_id = c.flexString(.parent_id)
    }
}

struct LiveStream: Decodable, Identifiable, Hashable {
    let stream_id: Int
    let name: String
    let stream_icon: String?
    let epg_channel_id: String?
    let category_id: String?
    let num: Int?

    var id: Int { stream_id }

    enum CodingKeys: String, CodingKey {
        case stream_id, name, stream_icon, epg_channel_id, category_id, num
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        stream_id = c.flexInt(.stream_id) ?? 0
        name = c.flexString(.name) ?? "Sender"
        stream_icon = c.flexString(.stream_icon)
        epg_channel_id = c.flexString(.epg_channel_id)
        category_id = c.flexString(.category_id)
        num = c.flexInt(.num)
    }

    /// Memberwise-Initializer bleibt erhalten (geht durch `init(from:)` sonst verloren).
    init(stream_id: Int, name: String, stream_icon: String? = nil,
         epg_channel_id: String? = nil, category_id: String? = nil, num: Int? = nil) {
        self.stream_id = stream_id
        self.name = name
        self.stream_icon = stream_icon
        self.epg_channel_id = epg_channel_id
        self.category_id = category_id
        self.num = num
    }
}

struct EpgResponse: Decodable {
    let epg_listings: [EpgListing]?
}

struct EpgListing: Decodable, Identifiable {
    let idRaw: String?
    let epg_id: String?
    let title: String?
    let lang: String?
    let start: String?
    let end: String?
    let description: String?
    let channel_id: String?
    let start_timestamp: String?
    let stop_timestamp: String?

    enum CodingKeys: String, CodingKey {
        case idRaw = "id"
        case epg_id, title, lang, start, end, description, channel_id, start_timestamp, stop_timestamp
    }

    var id: String { idRaw ?? UUID().uuidString }

    /// Xtream liefert Titel und Beschreibung oft base64-kodiert.
    var decodedTitle: String {
        Self.decodeBase64IfNeeded(title) ?? title ?? ""
    }

    var decodedDescription: String {
        Self.decodeBase64IfNeeded(description) ?? description ?? ""
    }

    private static func decodeBase64IfNeeded(_ value: String?) -> String? {
        guard let value, !value.isEmpty else { return nil }
        guard let data = Data(base64Encoded: value),
              let text = String(data: data, encoding: .utf8) else { return nil }
        // Nur übernehmen, wenn wirklich lesbarer Text dabei herauskommt.
        let printable = text.unicodeScalars.allSatisfy { !$0.properties.isDefaultIgnorableCodePoint }
        return printable && !text.isEmpty ? text : nil
    }
}

// MARK: - VOD und Serien

struct VodStream: Decodable, Identifiable, Hashable {
    let stream_id: Int
    let name: String
    let stream_icon: String?
    let category_id: String?
    let container_extension: String?
    let rating: String?
    let year: String?
    let stream_type: String?
    /// YouTube-Video-ID oder komplette URL — nur bei Filmen gefüllt, für die
    /// das Panel einen Trailer hinterlegt hat.
    let trailer: String?
    /// TMDB-ID (String) für Metadaten über das eigene Backend.
    let tmdb: String?

    var id: Int { stream_id }
    var hasTrailer: Bool { trailerURL != nil }
    var trailerURL: URL? { Self.youtubeURL(trailer) }

    /// Baut aus einer YouTube-ID oder einer kompletten URL einen öffnungsfähigen Link.
    static func youtubeURL(_ raw: String?) -> URL? {
        guard let text = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
        if text.lowercased().hasPrefix("http") { return URL(string: text) }
        return URL(string: "https://www.youtube.com/watch?v=\(text)")
    }
    var isHLS: Bool { (container_extension ?? "").lowercased() == "m3u8" }
    var isPlayableByAVPlayer: Bool {
        let ext = (container_extension ?? "mp4").lowercased()
        return ["mp4", "mov", "m4v", "m3u8", "ts"].contains(ext)
    }

    enum CodingKeys: String, CodingKey {
        case stream_id, name, stream_icon, category_id, container_extension,
             rating, year, stream_type, trailer, tmdb
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        stream_id = c.flexInt(.stream_id) ?? 0
        name = c.flexString(.name) ?? "Film"
        stream_icon = c.flexString(.stream_icon)
        category_id = c.flexString(.category_id)
        container_extension = c.flexString(.container_extension)
        rating = c.flexString(.rating)
        year = c.flexString(.year)
        stream_type = c.flexString(.stream_type)
        trailer = c.flexString(.trailer)
        tmdb = c.flexString(.tmdb)
    }

    /// Memberwise-Initializer bleibt erhalten (geht durch `init(from:)` sonst verloren).
    init(stream_id: Int, name: String, stream_icon: String? = nil,
         category_id: String? = nil, container_extension: String? = nil,
         rating: String? = nil, year: String? = nil, stream_type: String? = nil,
         trailer: String? = nil, tmdb: String? = nil) {
        self.stream_id = stream_id
        self.name = name
        self.stream_icon = stream_icon
        self.category_id = category_id
        self.container_extension = container_extension
        self.rating = rating
        self.year = year
        self.stream_type = stream_type
        self.trailer = trailer
        self.tmdb = tmdb
    }
}

struct VodInfoResponse: Decodable {
    struct Info: Decodable {
        let movie_image: String?
        let plot: String?
        let genre: String?
        let releasedate: String?
        let duration: String?
        let rating: String?
        let backdrop_path: [String]?
        let trailer: String?
    }
    struct MovieData: Decodable {
        let stream_id: Int?
        let name: String?
        let container_extension: String?
    }
    let info: Info?
    let movie_data: MovieData?
}

struct SeriesStream: Decodable, Identifiable, Hashable {
    let series_id: Int
    let name: String
    let cover: String?
    let category_id: String?
    let plot: String?
    let rating: String?

    var id: Int { series_id }

    enum CodingKeys: String, CodingKey {
        case series_id, name, cover, category_id, plot, rating
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        series_id = c.flexInt(.series_id) ?? 0
        name = c.flexString(.name) ?? "Serie"
        cover = c.flexString(.cover)
        category_id = c.flexString(.category_id)
        plot = c.flexString(.plot)
        rating = c.flexString(.rating)
    }
}

struct SeriesInfoResponse: Decodable {
    struct Episode: Decodable, Identifiable, Hashable {
        let id: String
        let episode_num: Int?
        let title: String?
        let container_extension: String?
        let info: EpisodeInfo?

        struct EpisodeInfo: Decodable, Hashable {
            let plot: String?
            let duration: String?
            let movie_image: String?
        }

        var displayTitle: String {
            let n = episode_num.map { "\($0). " } ?? ""
            return n + (title ?? "Episode")
        }

        static func == (lhs: Episode, rhs: Episode) -> Bool { lhs.id == rhs.id }
        func hash(into hasher: inout Hasher) { hasher.combine(id) }
    }

    let episodes: [String: [Episode]]?
    let seasons: [Season]?

    struct Season: Decodable, Hashable {
        let season_number: Int?
        let name: String?
    }
}

// MARK: - Downloads

struct DownloadEntry: Identifiable, Codable, Equatable {
    enum Kind: String, Codable { case movie, series, live }

    var id = UUID()
    var title: String
    var remoteURL: String
    var fileName: String
    var kind: Kind
    var bytesTotal: Int64? = nil
    var bytesReceived: Int64 = 0
    var isFinished = false
    var errorText: String? = nil

    var progress: Double {
        guard let total = bytesTotal, total > 0 else { return 0 }
        return min(1, Double(bytesReceived) / Double(total))
    }
}

// MARK: - Fehler

/// Speicherlage des Geräts, für die Anzeige im Download-Bereich.
struct SpeicherInfo {
    var frei: Int64
    var gesamt: Int64
    var downloadsBelegt: Int64

    var freiAnteil: Double {
        guard gesamt > 0 else { return 0 }
        return min(max(Double(frei) / Double(gesamt), 0), 1)
    }

    /// Unter 3 GB wird es eng: grosse Folgen schlagen beim Schreiben fehl.
    var wirdKnapp: Bool { frei < 3_000_000_000 }
}

extension Int64 {
    /// „1,2 GB" / „840 MB" in der Sprache des Geräts.
    var alsGroesse: String {
        ByteCountFormatter.string(fromByteCount: self, countStyle: .file)
    }
}


enum XtreamError: LocalizedError {
    case badURL
    case http(Int)
    case api(String)
    case decoding(String)

    var errorDescription: String? {
        switch self {
        case .badURL:
            return "Die Panel-Adresse ist ungültig."
        case .http(let code):
            return "Das Panel antwortet mit HTTP \(code)."
        case .api(let message):
            return message
        case .decoding(let detail):
            return "Die Antwort des Panels konnte nicht gelesen werden. (\(detail))"
        }
    }
}
