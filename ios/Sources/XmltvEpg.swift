import Foundation

/// Eine Sendung aus der XMLTV-Quelle des Providers.
struct EpgProgramme: Codable, Identifiable, Hashable {
    let channelId: String
    let start: Date
    let stop: Date
    let title: String
    let desc: String?

    var id: String { "\(channelId)|\(start.timeIntervalSince1970)" }

    func isRunning(at now: Date = Date()) -> Bool {
        start <= now && now < stop
    }
}

/// EPG aus `xmltv.php` des Providers.
///
/// Vorbild: `XmltvEpg.kt`. Die XMLTV-Datei ist groß (zweistellige MB) —
/// deshalb wird sie gestreamt geparst (XMLParser/SAX, kein DOM), der
/// Ergebnisindex als kompakte JSON-Datei zwischengespeichert und nur
/// einmal pro Tag neu aufgebaut.
@MainActor
final class XmltvEpg: ObservableObject {
    @Published private(set) var isReady = false
    @Published private(set) var isLoading = false
    @Published private(set) var status: String?

    /// Kanal-ID → sortierte Sendungen.
    private var index: [String: [EpgProgramme]] = [:]
    /// Normalisierter Kanalname → Sendungen (Fallback, wenn epg_channel_id fehlt).
    private var nameIndex: [String: [EpgProgramme]] = [:]
    /// XMLTV-Kanal-ID → display-name (wird zusammen mit dem Index gecacht).
    private var channelNames: [String: String] = [:]

    private let fm = FileManager.default
    private var cacheDir: URL {
        let base = fm.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("epg", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }
    private var xmlFile: URL { cacheDir.appendingPathComponent("epg.xml") }
    private var indexFile: URL { cacheDir.appendingPathComponent("epg.index.json") }

    nonisolated static func normName(_ name: String) -> String {
        var value = DisplayTitle.clean(name)
            .folding(options: [.diacriticInsensitive, .caseInsensitive],
                     locale: Locale(identifier: "de_DE"))
            .lowercased()
        value = value.replacingOccurrences(
            of: "[^a-z0-9 ]", with: " ", options: .regularExpression)
        var tokens = value.split(separator: " ").map(String.init)
        let laender: Set<String> = [
            "de", "at", "ch", "tr", "uk", "us", "usa", "nl", "be", "pl",
            "fr", "it", "es", "pt", "cz", "sk", "hu", "ro", "bg", "gr",
        ]
        if tokens.count > 1, laender.contains(tokens[0]) {
            tokens.removeFirst()
        }
        let qualitaet: Set<String> = [
            "hd", "fhd", "sd", "uhd", "4k", "8k", "fullhd", "h265", "hevc",
        ]
        while let last = tokens.last, qualitaet.contains(last) {
            tokens.removeLast()
        }
        return tokens.joined(separator: " ")
    }

    // MARK: Laden

    /// Lädt (falls nötig) und parst das EPG. `force` erzwingt einen neuen Download.
    func ensureLoaded(urlString: String, force: Bool = false) async {
        guard !isLoading else { return }
        isLoading = true
        status = "EPG wird geladen …"
        defer { isLoading = false }

        // 1) Frischer Index vorhanden? Dann nur einlesen.
        if !force, let loaded = loadCachedIndex() {
            index = loaded.index
            channelNames = loaded.channelNames
            rebuildNameIndex()
            isReady = true
            status = nil
            return
        }

        // 2) XML besorgen (Download, wenn nicht vorhanden oder erzwungen)
        if force || !fm.fileExists(atPath: xmlFile.path) {
            guard let url = URL(string: urlString) else {
                status = "EPG-Adresse ungültig"
                return
            }
            status = "EPG wird heruntergeladen …"
            do {
                let (tmp, response) = try await URLSession.shared.download(from: url)
                guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                    status = "EPG-Download fehlgeschlagen"
                    return
                }
                try? fm.removeItem(at: xmlFile)
                try fm.moveItem(at: tmp, to: xmlFile)
            } catch {
                status = "EPG-Download fehlgeschlagen"
                return
            }
        }

        // 3) Streamend parsen
        status = "EPG wird ausgewertet …"
        let parsed = await Self.parse(xmlFile: xmlFile)
        guard !parsed.index.isEmpty else {
            status = "EPG konnte nicht gelesen werden"
            return
        }
        index = parsed.index
        channelNames = parsed.channelNames
        rebuildNameIndex()
        saveCachedIndex(parsed.index, channelNames: parsed.channelNames)
        isReady = true
        status = nil
    }

    private func rebuildNameIndex() {
        // XMLTV liefert die Kanalnamen im <channel>-Element; wir haben sie
        // beim Parsen mitgesammelt und hier nur nach Namen gruppiert.
        var byName: [String: [EpgProgramme]] = [:]
        for (_, list) in index {
            for programme in list {
                byName[Self.normName(programme.channelId), default: []].append(programme)
            }
        }
        for (id, name) in channelNames {
            if let list = index[id] {
                byName[Self.normName(name)] = list
            }
        }
        nameIndex = byName
    }

    // MARK: Abfragen

    /// „Läuft jetzt" + „Danach" für eine Kanalzeile.
    func nowAndNext(channelId: String?, channelName: String?, at now: Date = Date())
        -> (EpgProgramme?, EpgProgramme?) {
        let list = programmes(channelId: channelId, channelName: channelName)
        guard !list.isEmpty else { return (nil, nil) }
        if let current = list.first(where: { $0.isRunning(at: now) }) {
            let next = list.first { $0.start > current.start }
            return (current, next)
        }
        let upcoming = list.first { $0.start > now }
        return (nil, upcoming)
    }

    func programmes(channelId: String?, channelName: String?) -> [EpgProgramme] {
        if let id = channelId?.trimmingCharacters(in: .whitespaces), !id.isEmpty,
           let hit = index[id] {
            return hit
        }
        if let name = channelName, !name.isEmpty,
           let hit = nameIndex[Self.normName(name)] {
            return hit
        }
        return []
    }

    /// Sendungen im Zeitfenster — für das Grid.
    func programmes(channelId: String?, channelName: String?, from: Date, to: Date) -> [EpgProgramme] {
        programmes(channelId: channelId, channelName: channelName)
            .filter { $0.stop > from && $0.start < to }
    }

    func clearCache() {
        try? fm.removeItem(at: xmlFile)
        try? fm.removeItem(at: indexFile)
        index = [:]
        nameIndex = [:]
        channelNames = [:]
        isReady = false
        status = nil
    }

    // MARK: Cache

    private struct CachePayload: Codable {
        let index: [String: [EpgProgramme]]
        let channelNames: [String: String]
    }

    private func loadCachedIndex()
        -> (index: [String: [EpgProgramme]], channelNames: [String: String])? {
        guard fm.fileExists(atPath: indexFile.path) else { return nil }
        // Ein Tag alt? Dann neu aufbauen (EPG ändert sich täglich).
        if let attrs = try? fm.attributesOfItem(atPath: indexFile.path),
           let modified = attrs[.modificationDate] as? Date,
           Date().timeIntervalSince(modified) > 24 * 3600 {
            return nil
        }
        guard let data = try? Data(contentsOf: indexFile) else { return nil }
        if let payload = try? JSONDecoder().decode(CachePayload.self, from: data) {
            return (payload.index, payload.channelNames)
        }
        // Altbestand: vor dem display-name-Fix enthielt der Cache nur den Index.
        if let old = try? JSONDecoder().decode([String: [EpgProgramme]].self, from: data) {
            return (old, [:])
        }
        return nil
    }

    private func saveCachedIndex(_ value: [String: [EpgProgramme]],
                                 channelNames: [String: String]) {
        let payload = CachePayload(index: value, channelNames: channelNames)
        guard let data = try? JSONEncoder().encode(payload) else { return }
        try? data.write(to: indexFile)
    }

    // MARK: XML parsen (streaming)

    nonisolated private static func parse(xmlFile: URL) async
        -> (index: [String: [EpgProgramme]], channelNames: [String: String]) {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                guard let stream = InputStream(url: xmlFile) else {
                    continuation.resume(returning: ([:], [:]))
                    return
                }
                let delegate = XmltvParserDelegate()
                let parser = XMLParser(stream: stream)
                parser.delegate = delegate
                parser.shouldResolveExternalEntities = false
                _ = parser.parse()
                continuation.resume(returning: (delegate.index, delegate.channelNames))
            }
        }
    }

    /// XMLTV-Zeitstempel: "20261024120000 +0200"
    nonisolated static func parseTime(_ raw: String?) -> Date? {
        guard let text = raw?.trimmingCharacters(in: .whitespaces), text.count >= 14 else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMddHHmmss Z"
        if let date = formatter.date(from: text) { return date }
        formatter.dateFormat = "yyyyMMddHHmmss"
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter.date(from: String(text.prefix(14)))
    }
}

/// SAX-Parser: hält nur die laufende Sendung im Speicher, nicht das Dokument.
private final class XmltvParserDelegate: NSObject, XMLParserDelegate {
    var index: [String: [EpgProgramme]] = [:]
    var channelNames: [String: String] = [:]

    private var currentChannel: String?
    private var currentChannelElement: String?
    private var inDisplayName = false
    private var currentStart: Date?
    private var currentStop: Date?
    private var currentTitle: String?
    private var currentDesc: String?
    private var textBuffer = ""
    private var inProgramme = false

    func parser(_ parser: XMLParser, didStartElement elementName: String,
                namespaceURI: String?, qualifiedName: String?,
                attributes: [String: String] = [:]) {
        switch elementName {
        case "channel":
            currentChannelElement = attributes["id"]
        case "display-name":
            inDisplayName = true
            textBuffer = ""
        case "programme":
            inProgramme = true
            currentChannel = attributes["channel"]
            currentStart = XmltvEpg.parseTime(attributes["start"])
            currentStop = XmltvEpg.parseTime(attributes["stop"])
            currentTitle = nil
            currentDesc = nil
        case "title", "desc":
            textBuffer = ""
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard inProgramme || inDisplayName else { return }
        textBuffer += string
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String,
                namespaceURI: String?, qualifiedName: String?) {
        switch elementName {
        case "display-name":
            if let id = currentChannelElement {
                let name = textBuffer.trimmingCharacters(in: .whitespacesAndNewlines)
                if !name.isEmpty { channelNames[id] = name }
            }
            inDisplayName = false
            textBuffer = ""
        case "channel":
            currentChannelElement = nil
        case "title":
            if currentTitle == nil { currentTitle = textBuffer.trimmingCharacters(in: .whitespacesAndNewlines) }
            textBuffer = ""
        case "desc":
            if currentDesc == nil { currentDesc = textBuffer.trimmingCharacters(in: .whitespacesAndNewlines) }
            textBuffer = ""
        case "programme":
            defer {
                inProgramme = false
                currentChannel = nil
                currentStart = nil
                currentStop = nil
                currentTitle = nil
                currentDesc = nil
                textBuffer = ""
            }
            guard let channel = currentChannel,
                  let start = currentStart,
                  let stop = currentStop,
                  let title = currentTitle, !title.isEmpty
            else { return }
            let programme = EpgProgramme(channelId: channel,
                                         start: start,
                                         stop: stop,
                                         title: title,
                                         desc: currentDesc?.isEmpty == false ? currentDesc : nil)
            index[channel, default: []].append(programme)
        default:
            break
        }
    }

    func parserDidEndDocument(_ parser: XMLParser) {
        // Nach Zeit sortieren, damit „jetzt/danach" ohne Sortierschritt greift.
        for (key, list) in index {
            index[key] = list.sorted { $0.start < $1.start }
        }
    }
}
