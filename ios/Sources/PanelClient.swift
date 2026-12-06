import Foundation
import Security

// MARK: - Panel-Vertrag (panel.smartys.tech)

struct PanelProvider: Decodable, Identifiable {
    let label: String?
    let cipherServerUrl: String?
    let cipherUsername: String?
    let cipherPassword: String?

    /// Das Panel liefert snake_case (`cipher_server_url`). Ohne diese Zuordnung
    /// dekodiert der JSONDecoder die Felder stillschweigend zu `nil` — die
    /// Entschlüsselung meldet dann fälschlich „Passwort falsch".
    enum CodingKeys: String, CodingKey {
        case label
        case cipherServerUrl = "cipher_server_url"
        case cipherUsername = "cipher_username"
        case cipherPassword = "cipher_password"
    }

    var id: String { "\(label ?? "line")-\(cipherServerUrl?.prefix(24) ?? "")" }
}

struct PanelProvidersResponse: Decodable {
    let encrypted: Bool?
    let name: String?
    let salt: String?
    let iterations: Int?
    let providers: [PanelProvider]?
}

/// Kopplung und Line-Abruf gegen panel.smartys.tech.
///
/// Ablauf (identisch zu Desktop/Android):
///  1. `POST /api/v1/pair` mit `mac` (Player-ID) und `password` (Pairing-Passwort)
///     → `{ "token": … }`
///  2. `GET /api/v1/providers` mit `Authorization: Bearer <token>`
///     → `{ encrypted, name, salt, iterations, providers:[{label, cipherServerUrl,
///        cipherUsername, cipherPassword}] }`
///  3. Bei `encrypted: true` werden die drei `cipher*`-Felder mit dem
///     Sicherheits-Passwort entschlüsselt (siehe `SecCrypto`).
enum PanelClient {
    static let baseURL = URL(string: "https://panel.smartys.tech")!

    static func pair(playerId: String, pairingPassword: String) async throws -> String {
        var request = URLRequest(url: baseURL.appendingPathComponent("api/v1/pair"))
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        var form = URLComponents()
        form.queryItems = [
            URLQueryItem(name: "mac", value: playerId),
            URLQueryItem(name: "password", value: pairingPassword)
        ]
        request.httpBody = Data((form.percentEncodedQuery ?? "").utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw XtreamError.badURL }
        guard http.statusCode == 200 else { throw XtreamError.http(http.statusCode) }

        struct TokenBox: Decodable { let token: String }
        do {
            return try JSONDecoder().decode(TokenBox.self, from: data).token
        } catch {
            throw XtreamError.api("Das Panel hat kein Token geliefert. Pairing-Passwort prüfen.")
        }
    }

    static func providers(token: String) async throws -> PanelProvidersResponse {
        var request = URLRequest(url: baseURL.appendingPathComponent("api/v1/providers"))
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw XtreamError.badURL }
        guard http.statusCode == 200 else { throw XtreamError.http(http.statusCode) }
        return try JSONDecoder().decode(PanelProvidersResponse.self, from: data)
    }
}

// MARK: - Geräteidentität

/// Player-ID und Pairing-Passwort werden genau einmal erzeugt und bleiben
/// stabil — die Player-ID ist der Schlüssel, an den das Panel die verschlüsselten
/// Lines bindet (AAD). Geht sie verloren, muss neu gekoppelt werden.
///
/// Ablage im **Keychain**, nicht in UserDefaults: UserDefaults verschwinden mit
/// einer Deinstallation, der Keychain nicht. Bei Sideloading (7-Tage-Ablauf) wird
/// die App regelmäßig neu installiert — mit UserDefaults bekäme das Gerät dabei
/// eine neue Player-ID, die alte Panel-Line wäre unerreichbar.
///
/// Auflösungsreihenfolge der Player-ID (PLAYER-IDENTITY.md, v1):
///  1. vorhandener Keychain-Wert (ersatzweise alte UserDefaults-Altlast) —
///     **unantastbar**: nur lesen, nie ändern, nie neu ableiten
///  2. sonst deterministische Ableitung aus gerätestabilen Merkmalen
///     (`PlayerIdentity.derivePlayerId`), Quelle `"hw-v1"`
///  3. keine Merkmale lesbar → Zufall (nicht stabil), Quelle `"random"`
///
/// Keychain-Attribute (Service/Account-Namen, Accessibility) sind Teil des
/// Vertrags mit bestehenden Installationen und bleiben unverändert.
enum PanelIdentity {
    private static let idKey = "panel.playerid"
    private static let pwKey = "panel.pairingpw"

    /// Quelle der zuletzt vergebenen ID (`hw-v1` / `random`) — eigenes
    /// Keychain-Item, nur zur Diagnose; die ID selbst bleibt davon unberührt.
    private static let sourceKey = "player_id_source"

    /// Liest einen Wert aus dem Keychain und übernimmt dabei eine eventuell
    /// vorhandene UserDefaults-Altlast (Migration ohne ID-Wechsel).
    private static func load(_ key: String) -> String? {
        if let value = KeychainStore.string(key) { return value }
        if let legacy = UserDefaults.standard.string(forKey: key) {
            KeychainStore.set(legacy, for: key)
            return legacy
        }
        return nil
    }

    static var playerId: String {
        // Stufe 1: vorhandene ID — unantastbar, nur lesen (nie ändern, nie neu ableiten).
        if let existing = load(idKey) { return existing }
        // Stufe 2/3: neue ID. Erst deterministisch aus gerätestabilen
        // Merkmalen ableiten; nur ohne lesbaren Seed per Zufall würfeln.
        let seed = PlayerIdentity.deviceSeed()
        let value: String
        let source: String
        if seed.isEmpty {
            var bytes = [UInt8](repeating: 0, count: 6)
            _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
            // Byte 0 auf "lokal administriert" setzen — kollidiert nie mit echter Hardware-MAC.
            bytes[0] = (bytes[0] & 0xFE) | 0x02
            value = bytes.map { String(format: "%02X", $0) }.joined(separator: ":")
            source = "random"
        } else {
            value = PlayerIdentity.derivePlayerId(seed: seed)
            source = "hw-v1"
        }
        KeychainStore.set(value, for: idKey)
        KeychainStore.set(source, for: sourceKey)
        return value
    }

    static var pairingPassword: String {
        if let existing = load(pwKey) { return existing }
        let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        var chars = [Character]()
        for _ in 0..<12 {
            var byte: UInt8 = 0
            _ = SecRandomCopyBytes(kSecRandomDefault, 1, &byte)
            chars.append(alphabet[Int(byte) % alphabet.count])
        }
        let value = String(chars)
        KeychainStore.set(value, for: pwKey)
        return value
    }

    static func reset() {
        KeychainStore.remove(idKey)
        KeychainStore.remove(pwKey)
        KeychainStore.remove(sourceKey)
        UserDefaults.standard.removeObject(forKey: idKey)
        UserDefaults.standard.removeObject(forKey: pwKey)
    }
}

/// Minimaler Keychain-Wrapper für genau diese zwei Werte.
enum KeychainStore {
    private static let service = "de.smartys.player.identity"

    private static func baseQuery(_ key: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
        ]
    }

    static func string(_ key: String) -> String? {
        var query = baseQuery(key)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let value = String(data: data, encoding: .utf8) else { return nil }
        return value
    }

    static func set(_ value: String, for key: String) {
        let data = Data(value.utf8)
        let query = baseQuery(key)
        let update: [String: Any] = [kSecValueData as String: data]

        if SecItemUpdate(query as CFDictionary, update as CFDictionary) == errSecItemNotFound {
            var add = query
            add[kSecValueData as String] = data
            add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            SecItemAdd(add as CFDictionary, nil)
        }
    }

    static func remove(_ key: String) {
        SecItemDelete(baseQuery(key) as CFDictionary)
    }
}
