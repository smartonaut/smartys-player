import AVFoundation
import Foundation

/// Verwaltet Offline-Downloads.
///
/// Zwei Wege, weil iOS hier streng ist:
/// - **Direktdateien** (mp4/mkv/…) über `URLSession` in `Documents/Downloads`
/// - **HLS** über `AVAssetDownloadURLSession` (das ist Apples einziger Weg,
///   eine .m3u8 inklusive Segmente offline verfügbar zu machen)
@MainActor
final class DownloadsStore: NSObject, ObservableObject {
    @Published private(set) var items: [DownloadEntry] = []

    private let fm = FileManager.default
    private var session: URLSession!
    private var taskToEntry: [Int: UUID] = [:]
    private var hlsTasks: [UUID: AVAssetDownloadTask] = [:]

    override init() {
        super.init()
        let config = URLSessionConfiguration.default
        session = URLSession(configuration: config, delegate: self, delegateQueue: nil)
        loadIndex()
        refreshFinishedFlags()
    }

    // MARK: Pfade

    nonisolated static var downloadsDirectory: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("Downloads", isDirectory: true)
    }

    private var indexURL: URL { Self.downloadsDirectory.appendingPathComponent("index.json") }

    func localURL(for entry: DownloadEntry) -> URL {
        Self.downloadsDirectory.appendingPathComponent(entry.fileName)
    }

    func isDownloaded(_ entry: DownloadEntry) -> Bool {
        fm.fileExists(atPath: localURL(for: entry).path)
    }

    /// Größe einer gespeicherten Datei in Bytes (0, wenn nicht vorhanden).
    func dateiGroesse(_ entry: DownloadEntry) -> Int64 {
        let pfad = localURL(for: entry).path
        guard let attrs = try? fm.attributesOfItem(atPath: pfad),
              let groesse = attrs[.size] as? NSNumber else { return 0 }
        return groesse.int64Value
    }

    /// Freier Gerätespeicher und der Anteil, den die Downloads belegen.
    ///
    /// `volumeAvailableCapacityForImportantUsage` ist der Wert, den iOS auch
    /// für eigene Speicherprüfungen heranzieht — er berücksichtigt bereits
    /// löschbare Caches, ist also realistischer als der rohe freie Platz.
    nonisolated func speicherInfo() -> SpeicherInfo {
        let fm = FileManager.default
        let wurzel = URL(fileURLWithPath: NSHomeDirectory())
        let werte = try? wurzel.resourceValues(
            forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey]
        )
        let frei = Int64(werte?.volumeAvailableCapacityForImportantUsage ?? 0)
        let gesamt = Int64(werte?.volumeTotalCapacity ?? 0)

        var belegt: Int64 = 0
        if let dateien = try? fm.contentsOfDirectory(
            at: Self.downloadsDirectory,
            includingPropertiesForKeys: [.fileSizeKey]
        ) {
            for datei in dateien {
                let groesse = (try? datei.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
                belegt += Int64(groesse)
            }
        }
        return SpeicherInfo(frei: frei, gesamt: gesamt, downloadsBelegt: belegt)
    }

    // MARK: Index

    private func loadIndex() {
        try? fm.createDirectory(at: Self.downloadsDirectory, withIntermediateDirectories: true)
        guard let data = try? Data(contentsOf: indexURL),
              let saved = try? JSONDecoder().decode([DownloadEntry].self, from: data) else { return }
        items = saved
    }

    private func saveIndex() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        try? data.write(to: indexURL, options: .atomic)
    }

    private func refreshFinishedFlags() {
        for i in items.indices where !items[i].isFinished {
            if fm.fileExists(atPath: localURL(for: items[i]).path) {
                items[i].isFinished = true
            }
        }
    }

    // MARK: Starten

    func enqueue(title: String, remoteURL: String, kind: DownloadEntry.Kind) {
        guard let url = URL(string: remoteURL) else { return }
        let ext = url.pathExtension.isEmpty ? (kind == .live ? "m3u8" : "mp4") : url.pathExtension
        let safeName = title
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let fileName = "\(safeName.isEmpty ? UUID().uuidString : safeName).\(ext)"

        var entry = DownloadEntry(title: title, remoteURL: remoteURL, fileName: fileName, kind: kind)
        entry.isFinished = false
        items.append(entry)
        saveIndex()

        if ext.lowercased() == "m3u8" {
            startHLS(entry: entry, url: url)
        } else {
            startFile(entry: entry, url: url)
        }
    }

    private func startFile(entry: DownloadEntry, url: URL) {
        let task = session.downloadTask(with: url)
        // Der Zielname reist im Task mit: Im Delegate unten ist der Store
        // (MainActor) nicht abfragbar, der Task selbst aber schon.
        task.taskDescription = entry.fileName
        taskToEntry[task.taskIdentifier] = entry.id
        task.resume()
    }

    private func startHLS(entry: DownloadEntry, url: URL) {
        let asset = AVURLAsset(url: url)
        let config = URLSessionConfiguration.background(withIdentifier: "de.smartys.player.hls")
        let hlsSession = AVAssetDownloadURLSession(configuration: config,
                                                  assetDownloadDelegate: self,
                                                  delegateQueue: .main)
        let task = hlsSession.makeAssetDownloadTask(asset: asset,
                                                    assetTitle: entry.title,
                                                    assetArtworkData: nil,
                                                    options: [AVAssetDownloadTaskMinimumRequiredMediaBitrateKey: 1_500_000])
        if let task {
            // Der AVAssetDownloadTask legt seinen Inhalt selbst ab; wir merken uns nur den Task.
            hlsTasks[entry.id] = task
            task.resume()
        } else {
            update(entry.id) { $0.errorText = "HLS-Download konnte nicht gestartet werden." }
        }
    }

    // MARK: Entfernen

    func remove(_ entry: DownloadEntry) {
        try? fm.removeItem(at: localURL(for: entry))
        if let task = hlsTasks[entry.id] { task.cancel() }
        hlsTasks[entry.id] = nil
        items.removeAll { $0.id == entry.id }
        saveIndex()
    }

    func cancel(_ entry: DownloadEntry) {
        for (identifier, entryID) in taskToEntry where entryID == entry.id {
            session.getAllTasks { tasks in
                tasks.first { $0.taskIdentifier == identifier }?.cancel()
            }
        }
        update(entry.id) { $0.errorText = "Abgebrochen" }
    }

    // MARK: Hilfen

    fileprivate func update(_ id: UUID, _ mutate: (inout DownloadEntry) -> Void) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        mutate(&items[index])
        saveIndex()
    }
}

// MARK: - Direktdateien

extension DownloadsStore: URLSessionDownloadDelegate {
    nonisolated func urlSession(_ session: URLSession,
                               downloadTask: URLSessionDownloadTask,
                               didFinishDownloadingTo location: URL) {
        let identifier = downloadTask.taskIdentifier
        let dateiName = downloadTask.taskDescription ?? location.lastPathComponent
        let ordner = Self.downloadsDirectory
        let ziel = ordner.appendingPathComponent(dateiName)
        let fm = FileManager.default

        // WICHTIG: hier synchron verschieben. Sobald diese Methode zurückkehrt,
        // löscht iOS die temporäre Datei — ein späterer Task fände sie nicht mehr.
        var fehler: Error?
        do {
            try fm.createDirectory(at: ordner, withIntermediateDirectories: true)
            if fm.fileExists(atPath: ziel.path) {
                try fm.removeItem(at: ziel)
            }
            try fm.moveItem(at: location, to: ziel)
        } catch {
            fehler = error
        }

        Task { @MainActor in
            guard let entryID = self.taskToEntry[identifier] else { return }
            if let fehler {
                self.update(entryID) {
                    $0.errorText = "Speichern fehlgeschlagen: \(fehler.localizedDescription)"
                }
            } else {
                self.update(entryID) {
                    $0.isFinished = true
                    $0.errorText = nil
                }
            }
            self.taskToEntry[identifier] = nil
        }
    }

    nonisolated func urlSession(_ session: URLSession,
                               downloadTask: URLSessionDownloadTask,
                               didWriteData bytesWritten: Int64,
                               totalBytesWritten: Int64,
                               totalBytesExpectedToWrite: Int64) {
        let identifier = downloadTask.taskIdentifier
        Task { @MainActor in
            guard let entryID = self.taskToEntry[identifier] else { return }
            self.update(entryID) {
                $0.bytesReceived = totalBytesWritten
                $0.bytesTotal = totalBytesExpectedToWrite > 0 ? totalBytesExpectedToWrite : nil
            }
        }
    }

    nonisolated func urlSession(_ session: URLSession,
                               task: URLSessionTask,
                               didCompleteWithError error: Error?) {
        guard let error else { return }
        let identifier = task.taskIdentifier
        Task { @MainActor in
            guard let entryID = self.taskToEntry[identifier] else { return }
            self.update(entryID) { $0.errorText = error.localizedDescription }
            self.taskToEntry[identifier] = nil
        }
    }
}

// MARK: - HLS

extension DownloadsStore: AVAssetDownloadDelegate {
    nonisolated func urlSession(_ session: URLSession,
                               assetDownloadTask: AVAssetDownloadTask,
                               didLoad timeRange: CMTimeRange,
                               totalTimeRangesLoaded loadedTimeRanges: [NSValue],
                               timeRangeExpectedToLoad: CMTimeRange) {
        let fraction: Double = {
            guard timeRangeExpectedToLoad.duration.seconds > 0 else { return 0 }
            let loaded = loadedTimeRanges.reduce(0.0) { $0 + $1.timeRangeValue.duration.seconds }
            return min(1.0, loaded / timeRangeExpectedToLoad.duration.seconds)
        }()
        Task { @MainActor in
            if let pair = self.hlsTasks.first(where: { $0.value == assetDownloadTask }) {
                self.update(pair.key) { $0.bytesReceived = Int64(fraction * 1000) ; $0.bytesTotal = 1000 }
            }
        }
    }

    nonisolated func urlSession(_ session: URLSession,
                               assetDownloadTask: AVAssetDownloadTask,
                               didFinishDownloadingTo location: URL) {
        Task { @MainActor in
            if let pair = self.hlsTasks.first(where: { $0.value == assetDownloadTask }) {
                self.update(pair.key) { entry in
                    entry.isFinished = true
                    entry.errorText = nil
                    entry.fileName = location.lastPathComponent
                }
            }
        }
    }
}
