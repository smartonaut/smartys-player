import SwiftUI

struct ChannelListView: View {
    @EnvironmentObject private var app: AppState
    @EnvironmentObject private var prefs: ChannelPrefs
    @EnvironmentObject private var epg: XmltvEpg
    @EnvironmentObject private var parental: ParentalControl

    @State private var playing: LiveStream?
    @State private var search = ""
    @State private var showEpg = false
    @State private var showGroups = false
    @State private var pendingUnlock: LiveStream?

    /// Muss vor dem Abspielen ein PIN abgefragt werden?
    private func needsPin(_ stream: LiveStream) -> Bool {
        guard parental.isEnabled, !parental.unlockedThisSession else { return false }
        if parental.isLocked(channelId: stream.stream_id) { return true }
        return ParentalControl.looksAdult(app.categoryName(for: stream))
            || ParentalControl.looksAdult(stream.name)
    }

    /// „Jetzt / Danach"-Zeile für einen Sender (nil, wenn kein EPG vorliegt).
    private func epgLine(for stream: LiveStream) -> String? {
        guard epg.isReady else { return nil }
        let (now, next) = epg.nowAndNext(channelId: stream.epg_channel_id, channelName: stream.name)
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        var parts: [String] = []
        if let now { parts.append("\(formatter.string(from: now.start)) \(now.title)") }
        if let next { parts.append("\(formatter.string(from: next.start)) \(next.title)") }
        return parts.isEmpty ? nil : parts.joined(separator: "  ·  ")
    }

    // MARK: Filter + Sortierung

    private var visibleStreams: [LiveStream] {
        let base = app.streams.filter { stream in
            if let catId = stream.category_id, prefs.isCategoryHidden(catId) { return false }
            if let selected = app.selectedCategory, stream.category_id != selected { return false }
            return true
        }
        let searched = search.isEmpty
            ? base
            : base.filter { $0.name.localizedCaseInsensitiveContains(search) }
        return prefs.sorted(searched)
    }

    private var favoriteStreams: [LiveStream] {
        visibleStreams.filter { prefs.isFavorite($0) }
    }

    private var remainingStreams: [LiveStream] {
        visibleStreams.filter { !prefs.isFavorite($0) }
    }

    /// Sender nach Kategorie gruppiert — Reihenfolge aus der Gruppen-Verwaltung.
    private var grouped: [(name: String, streams: [LiveStream])] {
        var buckets: [String: [LiveStream]] = [:]
        for stream in remainingStreams {
            buckets[stream.category_id ?? "", default: []].append(stream)
        }
        var rank: [String: Int] = [:]
        for (index, id) in prefs.orderedCategories(app.categories).map(\.category_id).enumerated() {
            rank[id] = index
        }
        return buckets
            .map { (id: $0.key, name: app.categoryName(for: $0.value[0]), streams: $0.value) }
            .sorted { a, b in
                let ra = rank[a.id] ?? Int.max
                let rb = rank[b.id] ?? Int.max
                if ra != rb { return ra < rb }
                return a.name.localizedStandardCompare(b.name) == .orderedAscending
            }
            .map { (name: $0.name, streams: $0.streams) }
    }

    // MARK: UI

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button("Alle Sender") {
                        Task { await app.selectCategory(nil) }
                    }
                    .fontWeight(app.selectedCategory == nil ? .semibold : .regular)

                    ForEach(prefs.orderedCategories(app.categories).filter { !prefs.isCategoryHidden($0.category_id) }) { category in
                        Button(category.category_name) {
                            Task { await app.selectCategory(category.category_id) }
                        }
                        .fontWeight(app.selectedCategory == category.category_id ? .semibold : .regular)
                    }
                } header: {
                    HStack {
                        Text("Kategorie")
                        Spacer()
                        if let selected = app.selectedCategory {
                            Button("Alle") { Task { await app.selectCategory(nil) } }
                                .font(.caption)
                        }
                    }
                }

                if !favoriteStreams.isEmpty {
                    Section("Favoriten") {
                        ForEach(favoriteStreams) { channelRow($0) }
                    }
                }

                if prefs.groupByCategory {
                    ForEach(grouped, id: \.name) { group in
                        Section(group.name) {
                            ForEach(group.streams) { channelRow($0) }
                        }
                    }
                } else {
                    Section {
                        ForEach(remainingStreams) { channelRow($0) }
                    } header: {
                        Text("\(remainingStreams.count) Sender")
                    }
                }
            }
            .listStyle(.plain)
            .searchable(text: $search, prompt: "Sender suchen")
            .navigationTitle("Live")
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    Button {
                        showEpg = true
                    } label: {
                        Image(systemName: "calendar")
                    }
                    .accessibilityLabel("Programm")

                    Button {
                        showGroups = true
                    } label: {
                        Image(systemName: "list.bullet.indent")
                    }
                    .accessibilityLabel("Gruppen")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker("Sortieren nach", selection: $prefs.sortMode) {
                            ForEach(ChannelPrefs.SortMode.allCases) { mode in
                                Text(mode.label).tag(mode)
                            }
                        }
                        Toggle("Aufsteigend", isOn: $prefs.ascending)
                        Divider()
                        Toggle("Nach Kategorie gruppieren", isOn: $prefs.groupByCategory)
                        Divider()
                        Button("Abmelden", role: .destructive) { app.logout() }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .refreshable { await app.load() }
            .task {
                if app.streams.isEmpty { await app.load() }
                // EPG im Hintergrund nachladen (große XMLTV-Datei, blockiert die Liste nicht)
                if !epg.isReady {
                    await app.ensureEpgLoaded(epg)
                }
            }
            .sheet(isPresented: $showEpg) {
                EpgGrid(streams: visibleStreams, epgSource: app.xmltvURLString)
                    .environmentObject(app)
                    .environmentObject(epg)
            }
            .sheet(isPresented: $showGroups) {
                GroupPickerView()
                    .environmentObject(app)
                    .environmentObject(prefs)
            }
            .sheet(item: $pendingUnlock) { stream in
                PinGate(title: "PIN eingeben",
                        subtitle: "„\(DisplayTitle.clean(stream.name))“ ist gesperrt") {
                    pendingUnlock = nil
                    playing = stream
                } onCancel: {
                    pendingUnlock = nil
                }
                .environmentObject(parental)
            }
            .overlay {
                if app.isLoading && app.streams.isEmpty {
                    ProgressView("Lade Sender …")
                } else if app.streams.isEmpty, let error = app.errorText {
                    ContentUnavailableView("Keine Sender",
                                           systemImage: "antenna.radiowaves.left.and.right.slash",
                                           description: Text(error))
                }
            }
            .fullScreenCover(item: $playing) { stream in
                PlayerView(stream: stream)
            }
        }
    }

    private func channelRow(_ stream: LiveStream) -> some View {
        Button {
            if needsPin(stream) {
                pendingUnlock = stream
            } else {
                playing = stream
            }
        } label: {
            ChannelRow(stream: stream,
                       isFavorite: prefs.isFavorite(stream),
                       isLocked: parental.isEnabled && parental.isLocked(channelId: stream.stream_id),
                       epgLine: epgLine(for: stream))
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .trailing) {
            Button {
                prefs.toggleFavorite(stream)
            } label: {
                Label(prefs.isFavorite(stream) ? "Kein Favorit" : "Favorit",
                      systemImage: prefs.isFavorite(stream) ? "star.slash" : "star")
            }
            .tint(.yellow)

            Button {
                parental.toggleLock(channelId: stream.stream_id)
            } label: {
                Label(parental.isLocked(channelId: stream.stream_id) ? "Entsperren" : "Sperren",
                      systemImage: parental.isLocked(channelId: stream.stream_id) ? "lock.open" : "lock")
            }
            .tint(.red)
        }
    }
}

private struct ChannelRow: View {
    let stream: LiveStream
    let isFavorite: Bool
    var isLocked: Bool = false
    var epgLine: String? = nil

    var body: some View {
        HStack(spacing: 12) {
            AsyncImage(url: URL(string: stream.stream_icon ?? "")) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFit()
                default:
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.secondary.opacity(0.15))
                        .overlay(Image(systemName: "tv").font(.caption).foregroundStyle(.secondary))
                }
            }
            .frame(width: 52, height: 32)
            .clipShape(RoundedRectangle(cornerRadius: 4))

            VStack(alignment: .leading, spacing: 2) {
                Text(DisplayTitle.clean(stream.name))
                    .lineLimit(1)
                    .foregroundStyle(.primary)
                if let epgLine {
                    Text(epgLine)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                } else if let num = stream.num {
                    Text("Nr. \(num)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 8)

            if isFavorite {
                Image(systemName: "star.fill")
                    .font(.caption)
                    .foregroundStyle(.yellow)
            }
            if isLocked {
                Image(systemName: "lock.fill")
                    .font(.caption)
                    .foregroundStyle(.red)
            }
            Image(systemName: "play.circle.fill")
                .font(.title3)
                .foregroundStyle(.tint)
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    ChannelListView()
        .environmentObject(AppState())
        .environmentObject(ChannelPrefs())
        .environmentObject(XmltvEpg())
        .environmentObject(ParentalControl())
}
