import XCTest

/// Tests für die Player-ID-Ableitung nach PLAYER-IDENTITY.md (v1).
///
/// Der Testvektor ist Teil der plattformübergreifenden Spezifikation und muss
/// auf JEDER Plattform (Enigma2, Android, Desktop, Tizen, webOS, iOS) exakt
/// herauskommen — deshalb reine Funktion + dieser Test.
final class PlayerIdentityTests: XCTestCase {

    /// Verbindlicher Testvektor aus der Spezifikation.
    func testSpezifikationsTestvektor() {
        let seed = "boxtype=sf8008|sn=272400008A1E|chipset=3798mv200|board_revision=1.0|nic=d0:27:24:00:8a:1e"
        XCTAssertEqual(
            PlayerIdentity.derivePlayerId(seed: seed),
            "C2:75:9A:B3:8D:17"
        )
    }

    /// Byte 0: Bit 1 (lokal administriert) gesetzt, Bit 0 (Multicast) nie —
    /// kollidiert nicht mit echten Hardware-MACs.
    func testByte0LokalAdministriertUndUnicast() {
        for seed in ["", "a", "boxtype=sf8008|nic=d0:27:24:00:8a:1e"] {
            let id = PlayerIdentity.derivePlayerId(seed: seed)
            let first = id.split(separator: ":").first
            XCTAssertNotNil(first, "kein erstes Byte für seed=\(seed)")
            XCTAssertEqual(UInt8(first!, radix: 16)! & 0x03, 0x02,
                           "Byte 0 nicht lokal-administriert/Unicast für seed=\(seed)")
        }
    }

    /// Deterministisch, Format XX:XX:XX:XX:XX:XX in UPPERCASE.
    func testDeterministischUndFormat() {
        let a = PlayerIdentity.derivePlayerId(seed: "x")
        let b = PlayerIdentity.derivePlayerId(seed: "x")
        XCTAssertEqual(a, b)
        XCTAssertEqual(a.count, 17) // 6·2 Hex-Zeichen + 5 Doppelpunkte
        XCTAssertEqual(a.filter { $0 == ":" }.count, 5)
        XCTAssertEqual(a, a.uppercased())
        XCTAssertNotEqual(a, PlayerIdentity.derivePlayerId(seed: "y"))
    }

    /// Seed-Bestandteile, die fehlen, fallen weg — die Ableitung hängt nur am
    /// tatsächlich übergebenen String (reine Funktion, kein Environment-Zugriff).
    func testSeedIstReineEingabe() {
        // Identischer String → identische ID, egal wie er zustande kam.
        XCTAssertEqual(
            PlayerIdentity.derivePlayerId(seed: "idfv=X|model=iPhone"),
            PlayerIdentity.derivePlayerId(seed: "idfv=X|model=iPhone")
        )
    }
}