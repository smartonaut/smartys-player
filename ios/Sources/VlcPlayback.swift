import Foundation
import MobileVLCKit

/// Wiedergabe über MobileVLCKit.
///
/// AVPlayer kann nur HLS (.m3u8) und MP4/MOV. Der Großteil der Filme und
/// Serien kommt hier aber als **MKV** — das spielt AVPlayer nicht, VLCKit
/// schon. Live-TV bleibt bei AVPlayer, weil dort Picture-in-Picture und
/// AirPlay aus der System-API kommen und VLCKit das nicht kann.
@MainActor
final class VlcPlayback: NSObject, ObservableObject {
    @Published private(set) var position: Double = 0
    @Published private(set) var duration: Double = 0
    @Published private(set) var isPlaying = false
    @Published private(set) var isBuffering = false
    @Published private(set) var audioTracks: [String] = []
    @Published private(set) var subtitleTracks: [String] = []
    @Published private(set) var selectedAudio: Int32 = -1
    @Published private(set) var selectedSubtitle: Int32 = -1
    @Published private(set) var errorText: String?

    let player = VLCMediaPlayer()

    /// Bildanpassung: wie das Video in die Fläche gelegt wird.
    enum Bildmodus: String, CaseIterable, Identifiable {
        case original = "Original"
        case fuellen = "Füllen"
        case sechzehnNeun = "16:9 erzwingen"
        case vierDrei = "4:3 erzwingen"

        var id: String { rawValue }
        var symbol: String {
            switch self {
            case .original: return "rectangle.dashed"
            case .fuellen: return "rectangle.fill"
            case .sechzehnNeun: return "rectangle"
            case .vierDrei: return "rectangle.portrait"
            }
        }
    }

    @Published private(set) var bildmodus: Bildmodus = .original

    private var pendingStart: Double = 0
    private var didApplyStart = false

    override init() {
        super.init()
        player.delegate = self
        player.drawable = nil
    }

    var hatLaufzeit: Bool { duration.isFinite && duration > 1 }

    func load(_ url: URL, startAt: Double = 0) {
        errorText = nil
        position = startAt
        duration = 0
        pendingStart = startAt
        didApplyStart = false

        let media = VLCMedia(url: url)
        // Puffer: kurz halten, sonst startet Live-VOD träge
        media.addOption(":network-caching=1500")
        media.addOption(":clock-jitter=0")
        media.addOption(":clock-synchro=0")
        player.media = media
        player.play()
        isPlaying = true
        isBuffering = true
    }

    func togglePlay() {
        if player.isPlaying {
            player.pause()
            isPlaying = false
        } else {
            player.play()
            isPlaying = true
        }
    }

    func springe(_ sekunden: Double) {
        guard hatLaufzeit else { return }
        let ziel = min(max(sekunden, 0), duration)
        player.time = VLCTime(int: Int32(ziel * 1000))
        position = ziel
    }

    /// 0…1, wie es VLCKit für `position` erwartet.
    func setzeAnteil(_ anteil: Double) {
        let a = Float(min(max(anteil, 0), 1))
        player.position = a
        if hatLaufzeit { position = Double(a) * duration }
    }

    func stopp() {
        player.stop()
        player.drawable = nil
        isPlaying = false
    }

    // MARK: Spuren

    func spurenAktualisieren() {
        guard let namen = player.audioTrackNames as? [String],
              let indizes = player.audioTrackIndexes as? [Int32] else {
            audioTracks = []
            return
        }
        audioTracks = namen
        selectedAudio = player.currentAudioTrackIndex

        if let subNamen = player.videoSubTitlesNames as? [String],
           let subIndizes = player.videoSubTitlesIndexes as? [Int32] {
            subtitleTracks = subNamen
            selectedSubtitle = player.currentVideoSubTitleIndex
        } else {
            subtitleTracks = []
        }
        _ = indizes
    }

    func waehleAudio(_ index: Int) {
        guard let indizes = player.audioTrackIndexes as? [Int32], indizes.indices.contains(index) else { return }
        player.currentAudioTrackIndex = indizes[index]
        selectedAudio = indizes[index]
    }

    func waehleUntertitel(_ index: Int) {
        guard let indizes = player.videoSubTitlesIndexes as? [Int32] else { return }
        if index < 0 {
            player.currentVideoSubTitleIndex = -1
            selectedSubtitle = -1
            return
        }
        guard indizes.indices.contains(index) else { return }
        player.currentVideoSubTitleIndex = indizes[index]
        selectedSubtitle = indizes[index]
    }

    // MARK: Bildanpassung

    /// VLCKit erwartet für Seitenverhältnis und Zuschnitt `char *`, keine
    /// Swift-Strings — die Zeiger müssen so lange gültig bleiben, wie sie
    /// gesetzt sind, deshalb werden sie hier gehalten und beim Wechsel frei
    /// gegeben.
    private var aspectZeiger: UnsafeMutablePointer<CChar>?
    private var cropZeiger: UnsafeMutablePointer<CChar>?

    func setzeBildmodus(_ modus: Bildmodus) {
        bildmodus = modus

        if let alt = aspectZeiger { free(alt); aspectZeiger = nil }
        if let alt = cropZeiger { free(alt); cropZeiger = nil }
        player.videoAspectRatio = nil
        player.videoCropGeometry = nil

        switch modus {
        case .original:
            break
        case .fuellen:
            // Auf Bildschirmformat zuschneiden (Ränder verschwinden)
            let zeiger = strdup("16:9")
            cropZeiger = zeiger
            player.videoCropGeometry = zeiger
        case .sechzehnNeun:
            let zeiger = strdup("16:9")
            aspectZeiger = zeiger
            player.videoAspectRatio = zeiger
        case .vierDrei:
            let zeiger = strdup("4:3")
            aspectZeiger = zeiger
            player.videoAspectRatio = zeiger
        }
    }
}

extension VlcPlayback: VLCMediaPlayerDelegate {
    nonisolated func mediaPlayerTimeChanged(_ aNotification: Notification) {
        Task { @MainActor in
            let ms = self.player.time.intValue
            if ms > 0 { self.position = Double(ms) / 1000 }

            if self.duration <= 1,
               let laenge = self.player.media?.length.intValue, laenge > 0 {
                self.duration = Double(laenge) / 1000
            }

            // Weiterschauen: erst springen, wenn die Dauer bekannt ist
            if !self.didApplyStart, self.pendingStart > 5, self.duration > 1 {
                self.didApplyStart = true
                self.player.time = VLCTime(int: Int32(self.pendingStart * 1000))
            }

            // Sobald ein Bild läuft, ist der Ladezustand vorbei — VLCKit schickt
            // danach kein verlässliches State-Event mehr hinterher.
            if ms > 0 || self.player.isPlaying {
                self.isBuffering = false
            }

            self.spurenAktualisieren()
        }
    }

    nonisolated func mediaPlayerStateChanged(_ aNotification: Notification) {
        Task { @MainActor in
            switch self.player.state {
            case .playing:
                self.isPlaying = true
                self.isBuffering = false
            case .paused:
                self.isPlaying = false
                self.isBuffering = false
            case .buffering:
                // Nur vor dem ersten Bild anzeigen. Bei VLCKit kommt "buffering"
                // auch mitten im Film (Netzwerk) — dort soll nicht dauerhaft
                // ein Kreis über dem Bild stehen.
                self.isBuffering = self.player.time.intValue == 0
            case .error:
                self.isPlaying = false
                self.isBuffering = false
                self.errorText = "Dieser Stream lässt sich nicht wiedergeben."
            case .ended:
                self.isPlaying = false
            default:
                break
            }
        }
    }
}
