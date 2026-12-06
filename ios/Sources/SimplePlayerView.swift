import SwiftUI

/// Player für Filme, Serien und Downloads über MobileVLCKit.
///
/// Grund: Der Großteil der Filme kommt als **MKV**, und das spielt AVPlayer
/// nicht. VLCKit kann MKV, TS, AVI und die üblichen Audio-Codecs (AC3/E-AC3).
///
/// `startAt`: Position in Sekunden, an der begonnen wird (Weiterschauen).
/// `onClose`: meldet beim Verlassen Position und Gesamtdauer zurück.
/// `naechsteFolge`: bei Serien die folgende Episode. Ist sie gesetzt, läuft
/// die Abspann-Erkennung und der Abspann wird übersprungen.
struct SimplePlayerView: View {
    let url: URL
    let title: String
    var startAt: Double = 0
    var onClose: ((Double, Double) -> Void)? = nil
    var naechsteFolge: (() -> (url: URL, titel: String)?)? = nil

    @Environment(\.dismiss) private var dismiss
    @StateObject private var playback = VlcPlayback()
    @State private var reported = false
    @State private var showControls = true
    @State private var hideWorkItem: DispatchWorkItem?

    @State private var aktuellerTitel = ""
    @State private var creditsWatcher: CreditsWatcher?
    @State private var abspannErkannt = false
    @State private var countdown = 5
    @State private var countdownTimer: Timer?

    private var fortschritt: Binding<Double> {
        Binding(
            get: {
                min(max(playback.position, 0),
                    playback.hatLaufzeit ? playback.duration : max(playback.position, 1))
            },
            set: { neuerWert in playback.springe(neuerWert) }
        )
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VlcVideoView(playback: playback)
                .ignoresSafeArea()

            if playback.isBuffering {
                ProgressView().tint(.white)
            }

            if let fehler = playback.errorText {
                VStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle").font(.largeTitle)
                    Text(fehler).multilineTextAlignment(.center).padding(.horizontal)
                }
                .foregroundStyle(.white)
            }

            // Tippfläche: blendet das OSD ein/aus
            Color.black.opacity(0.001)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.easeInOut(duration: 0.2)) { showControls.toggle() }
                    planeAusblenden()
                }

            if abspannErkannt {
                abspannOverlay.transition(.opacity)
            } else if showControls {
                osd.transition(.opacity)
            }
        }
        .statusBarHidden()
        .onAppear {
            aktuellerTitel = title
            playback.load(url, startAt: startAt)
            starteAbspannErkennung()
            planeAusblenden()
        }
        .onDisappear {
            hideWorkItem?.cancel()
            countdownTimer?.invalidate()
            creditsWatcher?.stoppen()
            finish()
        }
    }

    // MARK: OSD

    private var osd: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                Button { finish() } label: {
                    Image(systemName: "xmark")
                        .font(.title3.weight(.semibold))
                        .padding(12)
                        .background(.black.opacity(0.45), in: Circle())
                }
                .tint(.white)

                Spacer()

                Text(aktuellerTitel)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.trailing)
                    .padding(8)
                    .background(.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 10))
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)

            Spacer()

            VStack(spacing: 10) {
                if playback.hatLaufzeit {
                    VStack(spacing: 4) {
                        Slider(value: fortschritt, in: 0...playback.duration) { editing in
                            if editing { hideWorkItem?.cancel() } else { planeAusblenden() }
                        }
                        .tint(.white)

                        HStack {
                            Text(zeit(playback.position))
                            Spacer()
                            Text(zeit(playback.duration))
                        }
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.white.opacity(0.85))
                    }
                }

                HStack(spacing: 28) {
                    Button { springe(-15) } label: {
                        Image(systemName: "gobackward.15").font(.title2)
                    }
                    Button {
                        playback.togglePlay()
                        planeAusblenden()
                    } label: {
                        Image(systemName: playback.isPlaying ? "pause.fill" : "play.fill")
                            .font(.title)
                    }
                    Button { springe(15) } label: {
                        Image(systemName: "goforward.15").font(.title2)
                    }
                }
                .tint(.white)

                // Bildanpassung, Tonspur, Untertitel
                HStack(spacing: 22) {
                    Menu {
                        ForEach(VlcPlayback.Bildmodus.allCases) { modus in
                            Button {
                                playback.setzeBildmodus(modus)
                                planeAusblenden()
                            } label: {
                                if modus == playback.bildmodus {
                                    Label(modus.rawValue, systemImage: "checkmark")
                                } else {
                                    Text(modus.rawValue)
                                }
                            }
                        }
                    } label: {
                        Label("Bild", systemImage: "aspectratio").font(.caption)
                    }

                    if playback.audioTracks.count > 1 {
                        Menu {
                            ForEach(Array(playback.audioTracks.enumerated()), id: \.offset) { index, name in
                                Button(name) {
                                    playback.waehleAudio(index)
                                    planeAusblenden()
                                }
                            }
                        } label: {
                            Label("Ton", systemImage: "waveform").font(.caption)
                        }
                    }

                    if !playback.subtitleTracks.isEmpty {
                        Menu {
                            Button("Aus") {
                                playback.waehleUntertitel(-1)
                                planeAusblenden()
                            }
                            ForEach(Array(playback.subtitleTracks.enumerated()), id: \.offset) { index, name in
                                Button(name) {
                                    playback.waehleUntertitel(index)
                                    planeAusblenden()
                                }
                            }
                        } label: {
                            Label("Untertitel", systemImage: "captions.bubble").font(.caption)
                        }
                    }
                }
                .tint(.white)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 14))
            .padding(.horizontal, 12)
            .padding(.bottom, 16)
        }
    }

    // MARK: Abspann

    private var abspannOverlay: some View {
        VStack(spacing: 14) {
            Text("Abspann erkannt")
                .font(.headline)
            Text("Nächste Folge in \(countdown) s")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(.white.opacity(0.8))

            HStack(spacing: 12) {
                Button("Bleiben") {
                    countdownTimer?.invalidate()
                    abspannErkannt = false
                    planeAusblenden()
                }
                .buttonStyle(.bordered)

                Button("Jetzt weiter") { naechsteStarten() }
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(20)
        .background(.black.opacity(0.85), in: RoundedRectangle(cornerRadius: 18))
        .foregroundStyle(.white)
    }

    private func starteAbspannErkennung() {
        // Nur bei Serien sinnvoll — bei einem Film gibt es kein "weiter".
        guard naechsteFolge != nil else { return }
        creditsWatcher?.stoppen()
        let watcher = CreditsWatcher(player: playback.player)
        watcher.onAbspann = { [self] in
            abspannErkannt = true
            countdown = 5
            starteCountdown()
        }
        creditsWatcher = watcher
        watcher.starten()
    }

    private func starteCountdown() {
        countdownTimer?.invalidate()
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            Task { @MainActor in
                if countdown > 0 { countdown -= 1 }
                if countdown <= 0 {
                    countdownTimer?.invalidate()
                    naechsteStarten()
                }
            }
        }
    }

    /// Wechselt im selben Player auf die nächste Folge.
    private func naechsteStarten() {
        countdownTimer?.invalidate()
        guard let naechsteFolge, let next = naechsteFolge() else {
            finish()
            return
        }
        // Position der laufenden Folge noch sichern
        if let onClose, playback.position.isFinite, playback.duration.isFinite {
            onClose(playback.position, playback.duration)
        }
        abspannErkannt = false
        creditsWatcher?.stoppen()
        aktuellerTitel = next.titel
        playback.load(next.url, startAt: 0)
        starteAbspannErkennung()
        planeAusblenden()
    }

    // MARK: Steuerung

    private func springe(_ sekunden: Double) {
        playback.springe(playback.position + sekunden)
        planeAusblenden()
    }

    /// OSD nach kurzer Zeit ausblenden, solange die Wiedergabe läuft.
    private func planeAusblenden() {
        hideWorkItem?.cancel()
        let work = DispatchWorkItem {
            guard playback.isPlaying else { return }
            withAnimation(.easeInOut(duration: 0.25)) { showControls = false }
        }
        hideWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 4, execute: work)
    }

    private func zeit(_ sekunden: Double) -> String {
        guard sekunden.isFinite, sekunden >= 0 else { return "--:--" }
        let gesamt = Int(sekunden.rounded())
        let h = gesamt / 3600
        let m = (gesamt % 3600) / 60
        let s = gesamt % 60
        return h > 0
            ? String(format: "%d:%02d:%02d", h, m, s)
            : String(format: "%d:%02d", m, s)
    }

    /// Meldet die Position genau einmal und räumt den Player ab.
    private func finish() {
        guard !reported else { return }
        reported = true
        countdownTimer?.invalidate()
        creditsWatcher?.stoppen()
        let sekunden = playback.position
        let gesamt = playback.duration
        playback.stopp()
        if let onClose, sekunden.isFinite, gesamt.isFinite {
            onClose(sekunden, gesamt)
        }
        dismiss()
    }
}
