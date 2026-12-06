import Foundation

/// Zugriff auf die Xtream-Codes-API eines IPTV-Panels.
/// Kapselt Login, Live-Kategorien, Live-Sender und Kurz-EPG.
actor XtreamClient {
    private let creds: XtreamCreds
    private let session: URLSession
    private let decoder = JSONDecoder()

    init(creds: XtreamCreds) {
        self.creds = creds
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 20
        config.timeoutIntervalForResource = 30
        config.waitsForConnectivity = true
        self.session = URLSession(configuration: config)
    }

    // MARK: URL-Bau

    private func apiURL(action: String?, extra: [URLQueryItem] = []) throws -> URL {
        guard var comp = URLComponents(string: creds.normalizedHost) else { throw XtreamError.badURL }
        comp.path = "/player_api.php"
        var items = [
            URLQueryItem(name: "username", value: creds.username),
            URLQueryItem(name: "password", value: creds.password)
        ]
        if let action { items.append(URLQueryItem(name: "action", value: action)) }
        items.append(contentsOf: extra)
        comp.queryItems = items
        guard let url = comp.url else { throw XtreamError.badURL }
        return url
    }

    private func get<T: Decodable>(_ type: T.Type,
                                   action: String? = nil,
                                   extra: [URLQueryItem] = []) async throws -> T {
        let url = try apiURL(action: action, extra: extra)
        let (data, response) = try await session.data(from: url)
        if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
            throw XtreamError.http(http.statusCode)
        }
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            let preview = String(data: data.prefix(200), encoding: .utf8) ?? "<kein UTF-8>"
            throw XtreamError.decoding("\(error) · Antwort: \(preview)")
        }
    }

    // MARK: Endpunkte

    func login() async throws -> LoginInfo {
        try await get(LoginInfo.self)
    }

    func liveCategories() async throws -> [Category] {
        let result = try await get([Category].self, action: "get_live_categories")
        return result.sorted { $0.category_name.localizedCaseInsensitiveCompare($1.category_name) == .orderedAscending }
    }

    func liveStreams(categoryId: String? = nil) async throws -> [LiveStream] {
        let extra = categoryId.map { [URLQueryItem(name: "category_id", value: $0)] } ?? []
        return try await get([LiveStream].self, action: "get_live_streams", extra: extra)
    }

    func shortEpg(streamId: Int, limit: Int = 2) async throws -> [EpgListing] {
        let response = try await get(
            EpgResponse.self,
            action: "get_short_epg",
            extra: [
                URLQueryItem(name: "stream_id", value: String(streamId)),
                URLQueryItem(name: "limit", value: String(limit))
            ]
        )
        return response.epg_listings ?? []
    }

    // MARK: Wiedergabe-URLs

    func vodCategories() async throws -> [Category] {
        let result = try await get([Category].self, action: "get_vod_categories")
        return result.sorted { $0.category_name.localizedCaseInsensitiveCompare($1.category_name) == .orderedAscending }
    }

    func vodStreams(categoryId: String? = nil) async throws -> [VodStream] {
        let extra = categoryId.map { [URLQueryItem(name: "category_id", value: $0)] } ?? []
        return try await get([VodStream].self, action: "get_vod_streams", extra: extra)
    }

    func vodInfo(streamId: Int) async throws -> VodInfoResponse {
        try await get(VodInfoResponse.self,
                      action: "get_vod_info",
                      extra: [URLQueryItem(name: "vod_id", value: String(streamId))])
    }

    func seriesCategories() async throws -> [Category] {
        let result = try await get([Category].self, action: "get_series_categories")
        return result.sorted { $0.category_name.localizedCaseInsensitiveCompare($1.category_name) == .orderedAscending }
    }

    func series(categoryId: String? = nil) async throws -> [SeriesStream] {
        let extra = categoryId.map { [URLQueryItem(name: "category_id", value: $0)] } ?? []
        return try await get([SeriesStream].self, action: "get_series", extra: extra)
    }

    func seriesInfo(seriesId: Int) async throws -> SeriesInfoResponse {
        try await get(SeriesInfoResponse.self,
                      action: "get_series_info",
                      extra: [URLQueryItem(name: "series_id", value: String(seriesId))])
    }

    /// HLS-URL für den AVPlayer (bevorzugt — PiP, AirPlay, Hintergrundton).
    nonisolated func hlsURL(streamId: Int, creds: XtreamCreds) -> URL? {
        URL(string: "\(creds.normalizedHost)/live/\(creds.username)/\(creds.password)/\(streamId).m3u8")
    }

    /// Rohes MPEG-TS — nur für MobileVLCKit-Fallback relevant.
    nonisolated func tsURL(streamId: Int, creds: XtreamCreds) -> URL? {
        URL(string: "\(creds.normalizedHost)/live/\(creds.username)/\(creds.password)/\(streamId).ts")
    }
}
