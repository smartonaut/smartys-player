import SwiftUI

@MainActor
final class AppState: ObservableObject {
    @Published var creds: XtreamCreds? = CredsStore.load()
    @Published var categories: [Category] = []
    @Published var streams: [LiveStream] = []
    @Published var selectedCategory: String? = nil
    @Published var isLoading = false
    @Published var errorText: String? = nil

    // VOD
    @Published var vodCategories: [Category] = []
    @Published var vodStreams: [VodStream] = []

    // Panel-Kopplung
    @Published var pendingUnlock: PanelProvidersResponse? = nil

    /// Schneller Kategorie-Name-Lookup (bei 8000 Sendern keine lineare Suche).
    private var catNameByID: [String: String] = [:]

    private func makeClient() -> XtreamClient? {
        guard let creds else { return nil }
        return XtreamClient(creds: creds)
    }

    // MARK: Login

    func login(host: String, user: String, pass: String) async {
        errorText = nil
        let candidate = XtreamCreds(host: host.trimmingCharacters(in: .whitespacesAndNewlines),
                                    username: user.trimmingCharacters(in: .whitespacesAndNewlines),
                                    password: pass)
        do {
            let client = XtreamClient(creds: candidate)
            let info = try await client.login()
            guard let auth = info.user_info?.auth, auth == 1 else {
                throw XtreamError.api("Login abgelehnt — Zugangsdaten prüfen.")
            }
            CredsStore.save(candidate)
            creds = candidate
            selectedCategory = nil
            await load()
        } catch {
            errorText = error.localizedDescription
        }
    }

    // MARK: Daten

    func load() async {
        guard let client = makeClient() else { return }
        isLoading = true
        errorText = nil
        defer { isLoading = false }
        do {
            if categories.isEmpty {
                categories = try await client.liveCategories()
                catNameByID = Dictionary(uniqueKeysWithValues: categories.map { ($0.category_id, $0.category_name) })
            }
            // Immer ALLE Sender laden und lokal filtern/sortieren: ein
            // Server-Roundtrip pro Kategorie-Wechsel ist bei 8000 Sendern
            // unbrauchbar langsam.
            streams = try await client.liveStreams(categoryId: nil)
        } catch {
            errorText = error.localizedDescription
        }
    }

    /// Kategorie-Wechsel filtert nur lokal — kein Netzzugriff.
    func selectCategory(_ id: String?) async {
        selectedCategory = id
    }

    func categoryName(for stream: LiveStream) -> String {
        guard let id = stream.category_id else { return "Ohne Kategorie" }
        return catNameByID[id] ?? "Ohne Kategorie"
    }

    /// XMLTV-Adresse für das EPG (nil, solange keine Line entschlüsselt ist).
    /// Wird hier gebaut statt im `actor XtreamClient`, weil die View sie
    /// synchron braucht.
    var xmltvURLString: String? {
        guard let creds else { return nil }
        guard var comp = URLComponents(string: creds.normalizedHost) else { return nil }
        comp.path = "/xmltv.php"
        comp.queryItems = [
            URLQueryItem(name: "username", value: creds.username),
            URLQueryItem(name: "password", value: creds.password)
        ]
        return comp.url?.absoluteString
    }

    /// Freies Panel-EPG, wenn der Provider sein XMLTV nicht liefert.
    /// Entspricht dem Fallback auf webOS/Tizen/Enigma2.
    var epgBackupURLString: String {
        "https://panel.smartys.tech/epg/DE.xml"
    }

    /// Provider zuerst, Panel nur wenn danach noch kein EPG vorliegt.
    /// `force` erzwingt beim manuellen Aktualisieren einen neuen Download.
    func ensureEpgLoaded(_ epg: XmltvEpg, force: Bool = false) async {
        if let primary = xmltvURLString {
            await epg.ensureLoaded(urlString: primary, force: force)
        }
        if !epg.isReady {
            await epg.ensureLoaded(urlString: epgBackupURLString, force: true)
        }
    }

    /// Line wechseln (Profilwechsel) — räumt die alten Listen ab.
    func switchLine(to newCreds: XtreamCreds?) {
        if let newCreds {
            CredsStore.save(newCreds)
        } else {
            CredsStore.clear()
        }
        creds = newCreds
        categories = []
        streams = []
        catNameByID = [:]
        selectedCategory = nil
        epgResetHint += 1
    }

    /// Zähler, an dem die Views erkennen, dass das EPG neu geladen werden muss.
    @Published var epgResetHint = 0

    func shortEpg(for stream: LiveStream) async -> [EpgListing] {
        guard let client = makeClient() else { return [] }
        return (try? await client.shortEpg(streamId: stream.stream_id)) ?? []
    }

    func hlsURL(for stream: LiveStream) -> URL? {
        guard let creds else { return nil }
        return URL(string: "\(creds.normalizedHost)/live/\(creds.username)/\(creds.password)/\(stream.stream_id).m3u8")
    }

    func logout() {
        CredsStore.clear()
        creds = nil
        categories = []
        streams = []
        selectedCategory = nil
        errorText = nil
        vodCategories = []
        vodStreams = []
    }

    // MARK: VOD

    func loadVod(categoryId: String? = nil) async {
        guard let client = makeClient() else { return }
        isLoading = true
        errorText = nil
        defer { isLoading = false }
        do {
            if vodCategories.isEmpty {
                vodCategories = try await client.vodCategories()
            }
            vodStreams = try await client.vodStreams(categoryId: categoryId)
        } catch {
            errorText = error.localizedDescription
        }
    }

    /// Nur die Gruppen der Filme laden — für die Gruppenverwaltung, ohne die
    /// komplette Filmliste zu ziehen.
    func loadVodCategories() async {
        guard vodCategories.isEmpty, let client = makeClient() else { return }
        vodCategories = (try? await client.vodCategories()) ?? []
    }

    func vodInfo(for stream: VodStream) async -> VodInfoResponse? {
        guard let client = makeClient() else { return nil }
        return try? await client.vodInfo(streamId: stream.stream_id)
    }

    func vodURL(for stream: VodStream) -> URL? {
        guard let creds else { return nil }
        let ext = stream.container_extension ?? "mp4"
        return URL(string: "\(creds.normalizedHost)/movie/\(creds.username)/\(creds.password)/\(stream.stream_id).\(ext)")
    }

    // MARK: Serien

    func loadSeries(categoryId: String? = nil) async -> [SeriesStream] {
        guard let client = makeClient() else { return [] }
        return (try? await client.series(categoryId: categoryId)) ?? []
    }

    func seriesCategories() async -> [Category] {
        guard let client = makeClient() else { return [] }
        return (try? await client.seriesCategories()) ?? []
    }

    func seriesInfo(seriesId: Int) async -> SeriesInfoResponse? {
        guard let client = makeClient() else { return nil }
        return try? await client.seriesInfo(seriesId: seriesId)
    }

    func episodeURL(episodeId: String, ext: String) -> URL? {
        guard let creds else { return nil }
        return URL(string: "\(creds.normalizedHost)/series/\(creds.username)/\(creds.password)/\(episodeId).\(ext)")
    }

    // MARK: Panel-Kopplung (verschlüsselte Lines)

    /// Koppelt das Gerät am Panel und holt die zugewiesenen Lines.
    /// Sind sie verschlüsselt, landet die Antwort in `pendingUnlock` und die
    /// Oberfläche fragt das Sicherheits-Passwort ab.
    func pairWithPanel() async {
        errorText = nil
        await MainActor.run { isLoading = true }
        defer { isLoading = false }
        do {
            let token = try await PanelClient.pair(playerId: PanelIdentity.playerId,
                                                   pairingPassword: PanelIdentity.pairingPassword)
            let response = try await PanelClient.providers(token: token)
            let list = response.providers ?? []
            if list.isEmpty {
                errorText = "Das Panel hat dieser Player-ID noch keine Line zugewiesen. Kopple sie auf panel.smartys.tech."
                return
            }
            if response.encrypted == true {
                pendingUnlock = response
            } else {
                errorText = "Das Panel liefert unverschlüsselte Lines — dieser Fall ist im iOS-Client noch nicht implementiert."
            }
        } catch {
            errorText = error.localizedDescription
        }
    }

    /// Entschlüsselt die Lines mit dem Sicherheits-Passwort (PBKDF2 + AES-256-GCM).
    /// Bei falschem Passwort passiert nichts außer einer Fehlermeldung.
    func unlock(with password: String) {
        guard let payload = pendingUnlock,
              let salt = payload.salt else { return }
        errorText = nil
        do {
            let iterations = payload.iterations ?? 310_000
            let key = try SecCrypto.deriveKey(password: password,
                                              saltB64: salt,
                                              iterations: iterations)
            let playerId = PanelIdentity.playerId
            guard let provider0 = payload.providers?.first,
                  let cipherHost = provider0.cipherServerUrl,
                  let cipherUser = provider0.cipherUsername,
                  let cipherPass = provider0.cipherPassword,
                  !cipherHost.isEmpty else {
                errorText = "Das Panel hat keine verschlüsselten Line-Daten geliefert. Im Panel prüfen, ob für dieses Gerät eine Line mit Sicherheits-Passwort hinterlegt ist."
                return
            }
            guard let host = SecCrypto.decrypt(tokenB64: cipherHost, key: key, playerId: playerId),
                  let user = SecCrypto.decrypt(tokenB64: cipherUser, key: key, playerId: playerId),
                  let pass = SecCrypto.decrypt(tokenB64: cipherPass, key: key, playerId: playerId),
                  !host.isEmpty, !user.isEmpty else {
                errorText = "Entschlüsselung fehlgeschlagen. Entweder ist das Sicherheits-Passwort falsch, oder die Line wurde für eine andere Player-ID (\(playerId)) verschlüsselt."
                return
            }
            let decoded = XtreamCreds(host: host, username: user, password: pass)
            CredsStore.save(decoded)
            creds = decoded
            pendingUnlock = nil
            selectedCategory = nil
            Task { await load() }
        } catch {
            errorText = error.localizedDescription
        }
    }
}
