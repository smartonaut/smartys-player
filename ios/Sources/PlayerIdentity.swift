import CryptoKit
import Foundation
import UIKit

// MARK: - Player-ID nach PLAYER-IDENTITY.md (v1)
//
// Die Panel-Line ist als AES-256-GCM-Ciphertext gespeichert, dessen AAD an
// die Player-ID bindet. Verliert das Gerät seine ID, ist die zugewiesene
// Line unwiederbringlich weg. Deshalb: eine *gespeicherte* ID hat absolute
// Priorität (siehe PanelIdentity — unantastbar), und *neue* IDs werden
// deterministisch aus gerätestabilen Merkmalen abgeleitet, damit dieselbe
// Hardware nach Neuinstallation/Reflash/Restore wieder dieselbe ID ergibt.
//
// Der Namespace-String unten ist Teil des Vertrags. Wird er geändert,
// ändern sich ALLE neu vergebenen IDs — nur mit Migration anfassen.

/// Ableitung der Player-ID — reine Funktion, damit der plattformübergreifende
/// Testvektor aus der Spezifikation unit-testbar ist
/// (siehe `Tests/PlayerIdentityTests.swift`).
enum PlayerIdentity {
    /// SHA-256 über `"smartys-iptv-player-id-v1|" + seed` (UTF-8), erste 6
    /// Bytes, Byte 0 lokal administriert + Unicast, UPPERCASE mit Doppelpunkten.
    static func derivePlayerId(seed: String) -> String {
        let digest = SHA256.hash(data: Data("smartys-iptv-player-id-v1|\(seed)".utf8))
        var bytes = Array(digest.prefix(6))
        // Bit 1 setzen (lokal administriert), Bit 0 löschen (Unicast):
        // nie eine echte Hardware-MAC, nie Multicast.
        bytes[0] = (bytes[0] & 0xFC) | 0x02
        return bytes.map { String(format: "%02X", $0) }.joined(separator: ":")
    }

    /// Seed aus gerätestabilen Merkmalen (iOS: IDFV + Modell), feste
    /// Reihenfolge, `|`-getrennt. **Fehlt ein Teil, fällt er weg** (nicht als
    /// leerer String anhängen) — sonst wäre die Ableitung nicht reproduzierbar.
    /// Leer, wenn gar keine Merkmale lesbar sind (Aufrufer würfelt dann Zufall).
    static func deviceSeed() -> String {
        var parts: [String] = []
        if let idfv = UIDevice.current.identifierForVendor?.uuidString, !idfv.isEmpty {
            parts.append("idfv=\(idfv)")
        }
        let model = UIDevice.current.model
        if !model.isEmpty {
            parts.append("model=\(model)")
        }
        return parts.joined(separator: "|")
    }
}