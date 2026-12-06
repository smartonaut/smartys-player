import XCTest

final class DisplayTitleTests: XCTestCase {
    func testInternationaleLaenderUndTags() {
        let faelle = [
            "DE - Das Erste HD": "Das Erste HD",
            "[AT] ORF 1": "ORF 1",
            "(CH) SRF 1": "SRF 1",
            "|TR| Show TV": "Show TV",
            "UK : BBC One": "BBC One",
            "USA / CNN": "CNN",
            "FR | TF1": "TF1",
            "DE-RTL": "RTL",
            "[4K] DE - RTL UHD": "RTL UHD",
        ]
        for (eingabe, erwartet) in faelle {
            XCTAssertEqual(DisplayTitle.clean(eingabe), erwartet, eingabe)
        }
    }

    func testEchteNamenBleiben() {
        for name in ["DELAY", "RTL2", "3sat", "BBC One", "CNN International"] {
            XCTAssertEqual(DisplayTitle.clean(name), name)
        }
    }

    func testLeerUndFallback() {
        XCTAssertEqual(DisplayTitle.clean(nil), "")
        XCTAssertEqual(DisplayTitle.clean(""), "")
        XCTAssertEqual(DisplayTitle.clean("[DE]"), "[DE]")
    }
}
