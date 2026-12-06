import AVFoundation
import SwiftUI

/// Nur die Video-Ebene, ohne AVKits eigene Bedienelemente.
///
/// `VideoPlayer` bringt Steuerung mit, die sich bei jedem Tippen über das
/// eigene OSD legt und bei HLS-Quellen oft gar keinen Laufzeitbalken zeigt.
/// Hier bleibt ausschließlich das Bild — das OSD macht die App selbst.
struct PlayerLayerView: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerUIView {
        let view = PlayerUIView()
        view.backgroundColor = .black
        view.playerLayer.videoGravity = .resizeAspect
        view.playerLayer.player = player
        return view
    }

    func updateUIView(_ uiView: PlayerUIView, context: Context) {
        if uiView.playerLayer.player !== player {
            uiView.playerLayer.player = player
        }
    }
}

final class PlayerUIView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }

    var playerLayer: AVPlayerLayer {
        // layerClass ist oben fest AVPlayerLayer — der Cast kann nicht scheitern
        layer as! AVPlayerLayer
    }
}
