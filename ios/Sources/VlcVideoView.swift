import SwiftUI
import UIKit

/// Die Video-Fläche von VLCKit.
///
/// VLCKit rendert in eine beliebige `UIView`, die man ihm als `drawable`
/// zuweist — es gibt keine fertige SwiftUI-Ansicht dafür.
struct VlcVideoView: UIViewRepresentable {
    let playback: VlcPlayback

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .black
        playback.player.drawable = view
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        if playback.player.drawable as? UIView !== uiView {
            playback.player.drawable = uiView
        }
    }

    static func dismantleUIView(_ uiView: UIView, coordinator: ()) {
        // drawable lösen, sonst hält VLCKit die Ansicht fest
    }
}
