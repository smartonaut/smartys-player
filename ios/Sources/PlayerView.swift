import AVKit
import SwiftUI

/// Live-TV: AVPlayer zuerst, VLCKit nur als Rückfall.
///
/// AVPlayer liefert Hardware-Decoding, Picture-in-Picture und AirPlay. Er kann
/// aber nur HLS — liefert das Panel einen Stream, den er nicht packt (rohes
/// TS, unbekannter Codec), bleibt das Bild schwarz. Deshalb läuft ein
/// Watchdog: schlägt der AVPlayerItem-Status fehl oder steht nach 12 s kein
/// Bild, übernimmt VLCKit ohne Zutun des Nutzers.
struct PlayerView: View {
    let stream: LiveStream

    @EnvironmentObject private var app: AppState
    @EnvironmentObject private var epg: XmltvEpg
    @EnvironmentObject private var recorder: Recorder
    @EnvironmentObject private var erinnerungen: ErinnerungenStore
    @Environment(\.dismiss) private var dismiss

    @State private var player: AVPlayer?
    @State private var errorText: String?
    @State private var epgNow: EpgListing?
    @State private var epgNext: EpgListing?

    @StateObject private var vlc = VlcPlayback()
    @State private var nutzeVlc = false
    @State private var watchdog: Timer?
    @State private var startZeit = Date()
    @State private var osdVisible = true
    @State private var osdHideTimer: Timer?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if nutzeVlc {
                VlcVideoView(playback: vlc)
                    .ignoresSafeArea()
                if vlc.isBuffering {
                    ProgressView().tint(.white)
                }
                if let fehler = vlc.errorText {
                    fehlerAnzeige(fehler)
                }
            } else if let player {
                PlayerLayerView(player: player)
                    .ignoresSafeArea()
            } else if let errorText {
                fehlerAnzeige(errorText)
            } else {
                ProgressView().tint(.white)
            }

            VStack {
                HStack(alignment: .top) {
                    Button {
                        beenden()
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.title3.weight(.semibold))
                            .padding(12)
                            .background(.black.opacity(0.35), in: Circle())
                    }
                    .tint(.white)

                    Spacer()

                    Button {
                        if recorder.isRecording {
                            recorder.stop()
                        } else if let url = app.hlsURL(for: stream) {
                            recorder.start(url: url, title: DisplayTitle.clean(stream.name))
                        }
                    } label: {
                        Image(systemName: recorder.isRecording ? "stop.circle.fill" : "record.circle")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(recorder.isRecording ? .red : .white)
                            .padding(12)
                            .background(.black.opacity(0.35), in: Circle())
                    }
                    .tint(.white)

                    Spacer()

                    // Erinnerung für die folgende Sendung
                    if let next = epgNext, let start = erinnerungStart(next) {
                        let geplant = erinnerungen.istGeplant(sender: stream.name, start: start)
                        Button {
                            Task {
                                if geplant {
                                    erinnerungen.abbrechen("\(stream.name)|\(Int(start.timeIntervalSince1970))")
                                } else {
                                    await erinnerungen.plane(titel: next.decodedTitle,
                                                             sender: stream.name,
                                                             start: start)
                                }
                            }
                        } label: {
                            Image(systemName: geplant ? "bell.fill" : "bell")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(geplant ? .yellow : .white)
                                .padding(12)
                                .background(.black.opacity(0.35), in: Circle())
                        }
                        .tint(.white)

                        Spacer()
                    }

                    if let icon = stream.stream_icon, let logoURL = URL(string: icon) {
                        AsyncImage(url: logoURL) { phase in
                            switch phase {
                            case .success(let image):
                                image.resizable().scaledToFit()
                            default:
                                Color.clear
                            }
                        }
                        .frame(width: 72, height: 42)
                        .padding(4)
                        .background(Color(red: 0.08, green: 0.13, blue: 0.24).opacity(0.72),
                                    in: RoundedRectangle(cornerRadius: 8))
                    }

                    VStack(alignment: .trailing, spacing: 2) {
                        Text(DisplayTitle.clean(stream.name))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        if let epgNow {
                            Text(epgNow.decodedTitle)
                                .font(.caption)
                                .foregroundStyle(.yellow)
                                .lineLimit(1)
                        }
                        if let epgNext {
                            Text("danach: \(epgNext.decodedTitle)")
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.75))
                                .lineLimit(1)
                        }
                        if let f = sendungsFortschritt {
                            VStack(alignment: .trailing, spacing: 2) {
                                ProgressView(value: f.anteil)
                                    .tint(.yellow)
                                    .frame(width: 110)
                                Text("noch \(f.restMinuten) Min")
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.white.opacity(0.7))
                            }
                            .padding(.top, 2)
                        }
                        // Sichtbar, wenn AVPlayer den Stream nicht konnte
                        if nutzeVlc {
                            Text("VLC")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.6))
                        }
                    }
                    .padding(8)
                    .background(.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 10))
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)

                Spacer()
            }
            .opacity(osdVisible ? 1 : 0)
            .allowsHitTesting(osdVisible)
            .accessibilityHidden(!osdVisible)
        }
        .contentShape(Rectangle())
        .onTapGesture { zeigeOsd() }
        .statusBarHidden()
        .onAppear(perform: start)
        .task {
            let listings = await app.shortEpg(for: stream)
            epgNow = listings.first
            epgNext = listings.count > 1 ? listings[1] : nil
            if listings.isEmpty {
                // Provider liefert nichts: XMLTV mit Panel-Fallback nutzen.
                await app.ensureEpgLoaded(epg)
                let (now, next) = epg.nowAndNext(
                    channelId: stream.epg_channel_id, channelName: stream.name)
                epgNow = now.map(epgListing)
                epgNext = next.map(epgListing)
            }
        }
        .onDisappear {
            beenden()
        }
    }

    private func epgListing(_ programme: EpgProgramme) -> EpgListing {
        EpgListing(
            idRaw: programme.id,
            epg_id: nil,
            title: programme.title,
            lang: nil,
            start: nil,
            end: nil,
            description: programme.desc,
            channel_id: programme.channelId,
            start_timestamp: String(Int(programme.start.timeIntervalSince1970)),
            stop_timestamp: String(Int(programme.stop.timeIntervalSince1970)))
    }

    /// Einblendung wie auf webOS/Tizen: nach 5 s ausblenden, Tippen ruft sie
    /// wieder auf und startet die Frist neu.
    private func zeigeOsd() {
        osdHideTimer?.invalidate()
        withAnimation(.easeInOut(duration: 0.2)) { osdVisible = true }
        osdHideTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: false) { _ in
            Task { @MainActor in
                withAnimation(.easeInOut(duration: 0.2)) { osdVisible = false }
            }
        }
    }

    /// Startzeit einer EPG-Sendung als Datum.
    private func erinnerungStart(_ listing: EpgListing) -> Date? {
        guard let roh = listing.start_timestamp, let sekunden = Double(roh), sekunden > 0 else { return nil }
        return Date(timeIntervalSince1970: sekunden)
    }

    private func fehlerAnzeige(_ text: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
            Text(text)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .foregroundStyle(.white)
    }

    // MARK: Wiedergabe

    private func start() {
        guard let url = app.hlsURL(for: stream) else {
            errorText = "Ungültige Stream-Adresse."
            return
        }
        errorText = nil
        startZeit = Date()
        let newPlayer = AVPlayer(url: url)
        newPlayer.allowsExternalPlayback = true
        // Etwas Vorlaufpuffer gegen Hakeligkeit bei Live-HLS.
        newPlayer.currentItem?.preferredForwardBufferDuration = 6
        player = newPlayer
        newPlayer.play()
        zeigeOsd()
        starteWatchdog()
    }

    /// Prüft alle 2 s, ob AVPlayer wirklich spielt — wenn nicht, übernimmt VLCKit.
    private func starteWatchdog() {
        watchdog?.invalidate()
        watchdog = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in
            Task { @MainActor in pruefeWiedergabe() }
        }
    }

    private func pruefeWiedergabe() {
        guard !nutzeVlc, let p = player else { return }

        if let item = p.currentItem, item.status == .failed {
            aufVlcUmstellen()
            return
        }

        let laeuft = p.timeControlStatus == .playing && p.currentTime().seconds > 0.5
        if laeuft {
            watchdog?.invalidate()
            watchdog = nil
            return
        }

        // Nach 12 s ohne Bild: der Stream ist für AVPlayer nicht abspielbar
        if Date().timeIntervalSince(startZeit) > 12 {
            aufVlcUmstellen()
        }
    }

    private func aufVlcUmstellen() {
        guard !nutzeVlc else { return }
        watchdog?.invalidate()
        watchdog = nil

        guard let url = app.hlsURL(for: stream) else {
            errorText = "Ungültige Stream-Adresse."
            return
        }
        player?.pause()
        player = nil
        nutzeVlc = true
        vlc.load(url)
    }

    private func beenden() {
        watchdog?.invalidate()
        watchdog = nil
        osdHideTimer?.invalidate()
        osdHideTimer = nil
        player?.pause()
        player = nil
        vlc.stopp()
    }

    /// Fortschritt der laufenden Sendung — bei Live-TV gibt es keine
    /// Dateilaufzeit, wohl aber einen Anfang und ein Ende im EPG.
    private var sendungsFortschritt: (anteil: Double, restMinuten: Int)? {
        guard
            let start = Double(epgNow?.start_timestamp ?? ""),
            let ende = Double(epgNow?.stop_timestamp ?? ""),
            ende > start
        else { return nil }
        let jetzt = Date().timeIntervalSince1970
        guard jetzt >= start else { return nil }
        let anteil = min(max((jetzt - start) / (ende - start), 0), 1)
        let restMinuten = max(0, Int((ende - jetzt) / 60))
        return (anteil, restMinuten)
    }
}

#Preview {
    PlayerView(stream: LiveStream(stream_id: 1, name: "Test", stream_icon: nil, epg_channel_id: nil, category_id: nil, num: 1))
        .environmentObject(AppState())
        .environmentObject(XmltvEpg())
}
