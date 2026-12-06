import AVFoundation
import Foundation

/// Aufnahme eines laufenden Senders auf das Gerät.
///
/// Vorbild: `Recorder.kt`. Auf iOS läuft das über `AVAssetDownloadURLSession` —
/// das ist der einzige Weg, einen HLS-Livestream vollständig zu speichern
/// (ein einfacher URL-Download würde nur die Playlist-Datei liefern).
@MainActor
final class Recorder: NSObject, ObservableObject {
    @Published private(set) var isRecording = false
    @Published private(set) var currentTitle: String?
    @Published private(set) var message: String?

    private var session: AVAssetDownloadURLSession?
    private var task: AVAssetDownloadTask?

    /// Zielordner für Aufnahmen (Dokumente/Aufnahmen).
    var recordingsDirectory: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("Aufnahmen", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    func recordings() -> [URL] {
        (try? FileManager.default.contentsOfDirectory(at: recordingsDirectory,
                                                      includingPropertiesForKeys: [.fileSizeKey]))
            ?? []
    }

    /// Startet die Aufnahme einer Stream-URL.
    func start(url: URL, title: String) {
        guard !isRecording else { return }
        message = nil

        let configuration = URLSessionConfiguration.background(withIdentifier: "smartys.recorder")
        let session = AVAssetDownloadURLSession(configuration: configuration,
                                               assetDownloadDelegate: self,
                                               delegateQueue: .main)
        // HLS-Profil: nur die Mediensegmente, keine zusätzliche Sprachspur erzwingen
        let asset = AVURLAsset(url: url)
        guard let task = session.makeAssetDownloadTask(asset: asset,
                                                       assetTitle: title,
                                                       assetArtworkData: nil,
                                                       options: nil) else {
            message = "Dieser Stream lässt sich nicht aufnehmen."
            return
        }
        task.taskDescription = title
        self.session = session
        self.task = task
        currentTitle = title
        isRecording = true
        task.resume()
    }

    func stop() {
        task?.cancel()
        task = nil
        session?.invalidateAndCancel()
        session = nil
        isRecording = false
        currentTitle = nil
    }

    private func finish(title: String, location: URL) {
        // Datei in den sichtbaren Aufnahme-Ordner verschieben
        let safeName = title.replacingOccurrences(of: "/", with: "-")
        let target = recordingsDirectory.appendingPathComponent("\(safeName).movpkg")
        try? FileManager.default.removeItem(at: target)
        do {
            try FileManager.default.moveItem(at: location, to: target)
            message = "Aufnahme gespeichert: \(safeName)"
        } catch {
            message = "Aufnahme beendet, aber Datei nicht verschiebbar."
        }
        isRecording = false
        currentTitle = nil
        task = nil
        session = nil
    }
}

extension Recorder: AVAssetDownloadDelegate {
    nonisolated func urlSession(_ session: URLSession,
                                assetDownloadTask: AVAssetDownloadTask,
                                didFinishDownloadingTo location: URL) {
        let title = assetDownloadTask.taskDescription ?? "Aufnahme"
        Task { @MainActor in
            self.finish(title: title, location: location)
        }
    }

    nonisolated func urlSession(_ session: URLSession,
                                task: URLSessionTask,
                                didCompleteWithError error: Error?) {
        guard let error else { return }
        Task { @MainActor in
            // Abbruch durch den Nutzer ist kein Fehler
            let nsError = error as NSError
            if nsError.code != NSURLErrorCancelled {
                self.message = "Aufnahme abgebrochen: \(nsError.localizedDescription)"
            }
            self.isRecording = false
            self.currentTitle = nil
        }
    }
}
