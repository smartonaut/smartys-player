import Foundation

/// Merkt sich die zuletzt erreichte Abspielposition, damit ein abgebrochener
/// Film oder eine Folge an derselben Stelle weiterläuft.
///
/// Vorbild: `ResumeStore.kt` der Android-App — gleiche Schlüssel-Konvention
/// (`movie:<streamId>` / `series:<episodeId>`), gleiche Regel: ab 95 %
/// gilt ein Titel als durchgespielt und der Eintrag wird gelöscht, damit
/// kein sinnloses „Fortsetzen" für einen fertigen Film erscheint.
@MainActor
final class ResumeStore: ObservableObject {
    private static let key = "resume.positions.v1"

    /// Schlüssel → Position in Sekunden.
    @Published private(set) var positions: [String: Double] = [:]

    init() {
        if let stored = UserDefaults.standard.dictionary(forKey: Self.key) as? [String: Double] {
            positions = stored
        }
    }

    static func movieKey(_ streamId: Int) -> String { "movie:\(streamId)" }
    static func episodeKey(_ episodeId: String) -> String { "series:\(episodeId)" }

    func position(for key: String) -> Double {
        positions[key] ?? 0
    }

    /// Position merken. `duration` 0 bedeutet „noch unbekannt" — dann wird
    /// nur gespeichert, wenn schon eine Position vorliegt.
    func save(key: String, position: Double, duration: Double) {
        guard position > 5 else { return }
        if duration > 0, position >= duration * 0.95 {
            clear(key: key)
            return
        }
        positions[key] = position
        persist()
    }

    func clear(key: String) {
        guard positions.removeValue(forKey: key) != nil else { return }
        persist()
    }

    /// Für „Weiterschauen"-Listen: alles mit gespeicherter Position.
    func recentKeys() -> [String] {
        positions.keys.sorted()
    }

    private func persist() {
        UserDefaults.standard.set(positions, forKey: Self.key)
    }
}
