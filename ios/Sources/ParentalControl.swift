import Foundation
import CryptoKit

/// Kindersicherung: PIN-Sperre für FSK-18-Kanäle und -Filme.
///
/// Vorbild: `ParentalControl.kt` der Android-App. Der PIN wird nur als
/// SHA-256-Hash gespeichert, nie im Klartext.
@MainActor
final class ParentalControl: ObservableObject {
    private static let kHash = "parental.pinHash"
    private static let kEnabled = "parental.enabled"
    private static let kLockedChannels = "parental.lockedChannels"

    @Published private(set) var isEnabled: Bool
    /// Einzelne Kanäle, die zusätzlich gesperrt sind (Kanal-Langdruck in der APK).
    @Published private(set) var lockedChannels: Set<Int>

    /// Entsperrt für die laufende Sitzung — nach App-Neustart wieder zu.
    @Published var unlockedThisSession = false

    init() {
        let d = UserDefaults.standard
        isEnabled = d.bool(forKey: Self.kEnabled)
        lockedChannels = Set((d.array(forKey: Self.kLockedChannels) as? [Int]) ?? [])
        unlockedThisSession = false
    }

    // MARK: PIN

    private func hash(_ pin: String) -> String {
        let digest = SHA256.hash(data: Data(pin.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    var hasPin: Bool {
        UserDefaults.standard.string(forKey: Self.kHash)?.isEmpty == false
    }

    /// Setzt einen neuen PIN und aktiviert die Sperre.
    @discardableResult
    func setPin(_ pin: String) -> Bool {
        let trimmed = pin.trimmingCharacters(in: .whitespaces)
        guard trimmed.count >= 4 else { return false }
        UserDefaults.standard.set(hash(trimmed), forKey: Self.kHash)
        UserDefaults.standard.set(true, forKey: Self.kEnabled)
        isEnabled = true
        return true
    }

    func verify(_ pin: String) -> Bool {
        guard let stored = UserDefaults.standard.string(forKey: Self.kHash) else { return false }
        return stored == hash(pin.trimmingCharacters(in: .whitespaces))
    }

    /// Schaltet die Sperre ab — nur mit korrektem PIN.
    @discardableResult
    func disable(pin: String) -> Bool {
        guard verify(pin) else { return false }
        UserDefaults.standard.set(false, forKey: Self.kEnabled)
        isEnabled = false
        unlockedThisSession = true
        return true
    }

    // MARK: Kanäle

    func isLocked(channelId: Int) -> Bool { lockedChannels.contains(channelId) }

    func toggleLock(channelId: Int) {
        if lockedChannels.contains(channelId) {
            lockedChannels.remove(channelId)
        } else {
            lockedChannels.insert(channelId)
        }
        UserDefaults.standard.set(Array(lockedChannels), forKey: Self.kLockedChannels)
    }

    /// Muss vor dem Abspielen ein PIN erfragt werden?
    func needsPin(channelId: Int) -> Bool {
        guard isEnabled, !unlockedThisSession else { return false }
        return lockedChannels.contains(channelId)
    }

    /// Muss die App insgesamt gesperrt werden?
    func needsUnlock() -> Bool {
        isEnabled && !unlockedThisSession
    }

    /// Grobe FSK-18-Erkennung anhand von Kategorie- und Sendernamen.
    /// Panels markieren Adult-Inhalte nicht einheitlich — deshalb Textsuche.
    static func looksAdult(_ text: String) -> Bool {
        let lower = text.lowercased()
        let needles = ["fsk18", "fsk 18", "adult", "xxx", "erotic", "erotik", "porn", "18+"]
        return needles.contains { lower.contains($0) }
    }
}
