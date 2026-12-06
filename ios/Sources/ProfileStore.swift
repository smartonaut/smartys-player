import Foundation
import SwiftUI

/// Ein Zuschauerprofil mit eigener Line.
///
/// Vorbild: `Profiles.kt` der Android-App. Jedes Profil kann eine eigene
/// Line (Server/Benutzer/Passwort) haben — die Zugangsdaten liegen pro
/// Profil im Keychain, nie in den UserDefaults.
struct Profile: Codable, Identifiable, Hashable {
    let id: String
    var name: String
    var colorHex: String
}

@MainActor
final class ProfileStore: ObservableObject {
    @Published private(set) var profiles: [Profile] = []
    @Published private(set) var activeId: String?

    static let colors = ["#FFC94D", "#4DA6FF", "#7ED957", "#FF6B9D", "#B98CFF", "#FF8A4D"]

    private static let kProfiles = "profiles.v1"
    private static let kActive = "profiles.active"

    init() {
        load()
    }

    private func load() {
        let d = UserDefaults.standard
        if let data = d.data(forKey: Self.kProfiles),
           let list = try? JSONDecoder().decode([Profile].self, from: data) {
            profiles = list
        }
        activeId = d.string(forKey: Self.kActive)
    }

    private func persist() {
        let d = UserDefaults.standard
        d.set(try? JSONEncoder().encode(profiles), forKey: Self.kProfiles)
        d.set(activeId, forKey: Self.kActive)
    }

    // MARK: Profile verwalten

    @discardableResult
    func add(name: String, colorHex: String? = nil) -> Profile {
        let color = colorHex ?? Self.colors[profiles.count % Self.colors.count]
        let profile = Profile(id: UUID().uuidString, name: name, colorHex: color)
        profiles.append(profile)
        persist()
        return profile
    }

    func rename(_ id: String, to name: String) {
        guard let index = profiles.firstIndex(where: { $0.id == id }) else { return }
        profiles[index].name = name
        persist()
    }

    func remove(_ id: String) {
        profiles.removeAll { $0.id == id }
        KeychainStore.remove(Self.credsKey(id))
        if activeId == id { activeId = nil; persist() }
        else { persist() }
    }

    func setActive(_ id: String?) {
        activeId = id
        persist()
    }

    func active() -> Profile? {
        guard let id = activeId else { return nil }
        return profiles.first { $0.id == id }
    }

    // MARK: Line pro Profil

    private static func credsKey(_ profileId: String) -> String { "xtream.creds.profile.\(profileId)" }

    func creds(for profileId: String) -> XtreamCreds? {
        guard let text = KeychainStore.string(Self.credsKey(profileId)),
              let data = text.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(XtreamCreds.self, from: data)
    }

    func setCreds(_ creds: XtreamCreds?, for profileId: String) {
        guard let creds else {
            KeychainStore.remove(Self.credsKey(profileId))
            return
        }
        guard let data = try? JSONEncoder().encode(creds),
              let text = String(data: data, encoding: .utf8) else { return }
        KeychainStore.set(text, for: Self.credsKey(profileId))
    }

    func hasCreds(for profileId: String) -> Bool {
        creds(for: profileId) != nil
    }
}

extension Color {
    /// Baut eine Farbe aus "#RRGGBB" (Profilfarben).
    init?(hex: String) {
        var text = hex.trimmingCharacters(in: .whitespaces)
        if text.hasPrefix("#") { text.removeFirst() }
        guard text.count == 6, let value = UInt32(text, radix: 16) else { return nil }
        self.init(.sRGB,
                  red: Double((value >> 16) & 0xFF) / 255.0,
                  green: Double((value >> 8) & 0xFF) / 255.0,
                  blue: Double(value & 0xFF) / 255.0,
                  opacity: 1)
    }
}
