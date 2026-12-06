import CoreGraphics
import Foundation
import MobileVLCKit
import UIKit

/// Erkennt den Abspann (Credits) am Ende eines Films oder einer Folge.
///
/// Port der Desktop-/Android-Logik: Alle 2,5 s wird ein winziges Standbild
/// gezogen und auf Helligkeit und Bewegung zum vorherigen Bild geprüft.
/// Abspann = dunkel **und** nahezu still, zweimal hintereinander. Läuft nur
/// in den letzten drei Minuten, damit dunkle Szenen mitten im Film nicht
/// fälschlich auslösen.
@MainActor
final class CreditsWatcher {
    private static let intervall: TimeInterval = 2.5
    private static let dunkelSchwelle: Double = 0.16
    private static let stillSchwelle: Double = 0.12
    /// Drei Treffer in Folge (7,5 s) statt zwei — Abspänne sind oft minutenlang
    /// dunkel und still, dunkle Szenen im Film aber auch. Die längere Reihe
    /// filtert Zufallstreffer heraus, ohne den Sprung spürbar zu verzögern.
    private static let notwendigeFolge = 3
    /// Abspänne laufen oft 5 Minuten und länger.
    private static let aktivesFenster: Double = 420

    private let breite = 48
    private let hoehe = 27
    private let tmpPfad: String
    private weak var player: VLCMediaPlayer?

    private var laeuft = false
    private var ausgeloest = false
    private var folge = 0
    private var vorher: [UInt8]?

    var onAbspann: (() -> Void)?

    init(player: VLCMediaPlayer) {
        self.player = player
        self.tmpPfad = NSTemporaryDirectory() + "credits-snapshot.png"
    }

    func starten() {
        guard !laeuft else { return }
        laeuft = true
        ausgeloest = false
        folge = 0
        vorher = nil
        Schleife()
    }

    func stoppen() {
        laeuft = false
        vorher = nil
    }

    private func Schleife() {
        guard laeuft, !ausgeloest else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.intervall) { [weak self] in
            guard let self, self.laeuft, !self.ausgeloest else { return }
            self.pruefen()
            self.Schleife()
        }
    }

    private func pruefen() {
        guard let player else { return }

        let dauer = Double(player.media?.length.intValue ?? 0) / 1000
        let position = Double(player.time.intValue) / 1000
        guard dauer > 60 else { return }

        let rest = dauer - position
        guard rest > 0, rest <= Self.aktivesFenster else {
            vorher = nil
            return
        }

        guard let bild = standbild(player) else { return }
        guard let pixel = rgbaBytes(bild) else { return }

        let helligkeit = helligkeitWert(pixel)
        let bewegung = vorher.map { bewegungsWert(pixel, $0) } ?? 1
        vorher = pixel

        if helligkeit < Self.dunkelSchwelle && bewegung < Self.stillSchwelle {
            folge += 1
            if folge >= Self.notwendigeFolge {
                ausgeloest = true
                laeuft = false
                onAbspann?()
            }
        } else {
            folge = 0
        }
    }

    private func standbild(_ player: VLCMediaPlayer) -> UIImage? {
        player.saveVideoSnapshot(at: tmpPfad, withWidth: Int32(breite), andHeight: Int32(hoehe))
        return player.lastSnapshot
    }

    // MARK: Bildauswertung

    private func rgbaBytes(_ bild: UIImage) -> [UInt8]? {
        guard let cg = bild.cgImage else { return nil }
        var puffer = [UInt8](repeating: 0, count: breite * hoehe * 4)
        let farbraum = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(data: &puffer,
                                  width: breite,
                                  height: hoehe,
                                  bitsPerComponent: 8,
                                  bytesPerRow: breite * 4,
                                  space: farbraum,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: breite, height: hoehe))
        return puffer
    }

    private func helligkeitWert(_ pixel: [UInt8]) -> Double {
        var summe = 0.0
        var i = 0
        while i + 3 < pixel.count {
            let r = Double(pixel[i])
            let g = Double(pixel[i + 1])
            let b = Double(pixel[i + 2])
            summe += 0.299 * r + 0.587 * g + 0.114 * b
            i += 4
        }
        let n = Double(pixel.count / 4)
        return n > 0 ? (summe / (n * 255.0)) : 0
    }

    private func bewegungsWert(_ jetzt: [UInt8], _ vorher: [UInt8]) -> Double {
        guard jetzt.count == vorher.count, !jetzt.isEmpty else { return 1 }
        var summe = 0.0
        var i = 0
        while i + 3 < jetzt.count {
            summe += abs(Double(jetzt[i]) - Double(vorher[i]))
            summe += abs(Double(jetzt[i + 1]) - Double(vorher[i + 1]))
            summe += abs(Double(jetzt[i + 2]) - Double(vorher[i + 2]))
            i += 4
        }
        let n = Double(jetzt.count / 4)
        return n > 0 ? (summe / (n * 3 * 255.0)) : 1
    }
}
