import SwiftUI

// MARK: - Serien

struct SeriesListView: View {
    @EnvironmentObject private var app: AppState
    @EnvironmentObject private var prefs: ChannelPrefs

    @State private var items: [SeriesStream] = []
    @State private var categories: [Category] = []
    @State private var category: String? = nil
    @State private var search = ""
    @State private var loading = false
    @State private var selected: SeriesStream?
    @State private var showGroups = false

    /// Ausgeblendete Gruppe im Live-Bereich → auch hier weg (gleicher Name).
    /// Reihenfolge kommt aus dem eigenen Serien-Bereich.
    private var sichtbareKategorien: [Category] {
        prefs.orderedCategories(categories, scope: .series)
            .filter { !prefs.isGroupNameHidden($0.category_name) }
    }

    private var hiddenCategoryIDs: Set<String> {
        Set(categories.filter { prefs.isGroupNameHidden($0.category_name) }.map(\.category_id))
    }

    private var filtered: [SeriesStream] {
        let hidden = hiddenCategoryIDs
        let visible = items.filter { !hidden.contains($0.category_id ?? "") }
        guard !search.isEmpty else { return visible }
        return visible.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }

    private let columns = [GridItem(.adaptive(minimum: 110), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                if loading && items.isEmpty {
                    ProgressView("Lade Serien …").padding(.top, 60)
                } else if filtered.isEmpty {
                    ContentUnavailableView("Keine Serien", systemImage: "rectangle.stack")
                        .padding(.top, 40)
                } else {
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(filtered) { show in
                            Button { selected = show } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    AsyncImage(url: URL(string: show.cover ?? "")) { phase in
                                        switch phase {
                                        case .success(let image): image.resizable().scaledToFill()
                                        default:
                                            Rectangle().fill(Color.secondary.opacity(0.15))
                                                .overlay(Image(systemName: "rectangle.stack").foregroundStyle(.secondary))
                                        }
                                    }
                                    .frame(width: 110, height: 160)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))

                                    Text(show.name).font(.caption).lineLimit(2)
                                }
                                .frame(width: 110, alignment: .leading)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 8)
                }
            }
            .navigationTitle("Serien")
            .searchable(text: $search, prompt: "Serie suchen")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Menu {
                        Button("Alle Kategorien") { category = nil; reload() }
                        ForEach(sichtbareKategorien) { cat in
                            Button(cat.category_name) { category = cat.category_id; reload() }
                        }
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                    }

                    // Dasselbe Symbol wie im Live-Bereich
                    Button {
                        showGroups = true
                    } label: {
                        Image(systemName: "list.bullet.indent")
                    }
                    .accessibilityLabel("Gruppen verwalten")
                }
            }
            .task {
                if categories.isEmpty { categories = await app.seriesCategories() }
                if items.isEmpty { await load() }
            }
            .refreshable { await load() }
            .sheet(item: $selected) { show in
                SeriesDetailView(show: show)
            }
            .sheet(isPresented: $showGroups) {
                GroupPickerView(startScope: .series)
            }
        }
    }

    private func reload() { Task { await load() } }

    private func load() async {
        loading = true
        defer { loading = false }
        items = await app.loadSeries(categoryId: category)
    }
}

// MARK: - Serien-Detail (Staffeln und Episoden)

struct SeriesDetailView: View {
    let show: SeriesStream

    @EnvironmentObject private var app: AppState
    @EnvironmentObject private var downloads: DownloadsStore
    @EnvironmentObject private var resume: ResumeStore
    @Environment(\.dismiss) private var dismiss

    @State private var info: SeriesInfoResponse?
    @State private var playingURL: URL?
    @State private var playingTitle = ""
    @State private var playingEpisodeId: String?

    /// Staffeln aufsteigend sortiert, Episoden je Staffel nach Nummer.
    private var seasonKeys: [String] {
        (info?.episodes?.keys ?? Dictionary<String, [SeriesInfoResponse.Episode]>().keys)
            .sorted { (Int($0) ?? 0) < (Int($1) ?? 0) }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(alignment: .top, spacing: 14) {
                        AsyncImage(url: URL(string: show.cover ?? "")) { phase in
                            switch phase {
                            case .success(let image): image.resizable().scaledToFit()
                            default: Rectangle().fill(Color.secondary.opacity(0.15))
                            }
                        }
                        .frame(width: 88, height: 128)
                        .clipShape(RoundedRectangle(cornerRadius: 8))

                        VStack(alignment: .leading, spacing: 6) {
                            Text(show.name).font(.headline)
                            if let rating = show.rating, !rating.isEmpty, rating != "0" {
                                Text("Bewertung \(rating)").font(.caption).foregroundStyle(.secondary)
                            }
                            if let plot = show.plot, !plot.isEmpty {
                                Text(plot).font(.caption).lineLimit(6)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }

                if info == nil {
                    Section { ProgressView("Lade Staffeln …") }
                }

                ForEach(seasonKeys, id: \.self) { key in
                    let folgen = (info?.episodes?[key] ?? [])
                        .sorted { ($0.episode_num ?? 0) < ($1.episode_num ?? 0) }
                    Section {
                        ForEach(folgen) { episode in
                            HStack(spacing: 12) {
                                Button {
                                    abspielen(episode)
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(episode.displayTitle).font(.subheadline)
                                            if let plot = episode.info?.plot, !plot.isEmpty {
                                                Text(plot).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                                            }
                                        }
                                        Spacer()
                                        if resume.position(for: ResumeStore.episodeKey(episode.id)) > 5 {
                                            Image(systemName: "arrow.clockwise.circle")
                                                .foregroundStyle(.secondary)
                                        }
                                        Image(systemName: "play.circle").foregroundStyle(.tint)
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                // Offline-Laden je Folge: sichtbar, nicht nur per Wischen
                                Button {
                                    lade(episode)
                                } label: {
                                    downloadSymbol(episode)
                                        .frame(width: 26, height: 26)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.borderless)
                            }
                            .swipeActions(edge: .trailing) {
                                Button {
                                    lade(episode)
                                } label: {
                                    Label("Laden", systemImage: "arrow.down.circle")
                                }
                                .tint(.blue)
                            }
                        }
                    } header: {
                        HStack {
                            Text("Staffel \(key)")
                            Spacer()
                            if !folgen.isEmpty {
                                Button {
                                    ladeStaffel(folgen)
                                } label: {
                                    Label("Staffel laden", systemImage: "arrow.down.to.line")
                                        .font(.caption)
                                }
                                .textCase(nil)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Serie")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fertig") { dismiss() }
                }
            }
            .task { info = await app.seriesInfo(seriesId: show.series_id) }
            .fullScreenCover(item: Binding(
                get: { playingURL.map { URLBox(url: $0) } },
                set: { if $0 == nil { playingURL = nil } }
            )) { box in
                SimplePlayerView(
                    url: box.url,
                    title: playingTitle,
                    startAt: playingEpisodeId.map { resume.position(for: ResumeStore.episodeKey($0)) } ?? 0,
                    onClose: { position, duration in
                        if let id = playingEpisodeId {
                            resume.save(key: ResumeStore.episodeKey(id), position: position, duration: duration)
                        }
                    },
                    naechsteFolge: { naechsteEpisode() }
                )
            }
        }
    }

    // MARK: Wiedergabe und Downloads

    private func abspielen(_ episode: SeriesInfoResponse.Episode) {
        let ext = episode.container_extension ?? "mp4"
        guard let url = app.episodeURL(episodeId: episode.id, ext: ext) else { return }
        playingTitle = episode.displayTitle
        playingEpisodeId = episode.id
        playingURL = url
    }

    private func episodeURL(_ episode: SeriesInfoResponse.Episode) -> URL? {
        app.episodeURL(episodeId: episode.id, ext: episode.container_extension ?? "mp4")
    }

    /// Vorhandener Download-Eintrag zu einer Folge (läuft, fertig oder fehlerhaft).
    private func eintrag(_ episode: SeriesInfoResponse.Episode) -> DownloadEntry? {
        guard let url = episodeURL(episode) else { return nil }
        return downloads.items.first { $0.remoteURL == url.absoluteString }
    }

    /// Eine Folge in die Warteschlange legen — nicht doppelt.
    private func lade(_ episode: SeriesInfoResponse.Episode) {
        guard eintrag(episode) == nil, let url = episodeURL(episode) else { return }
        downloads.enqueue(title: episode.displayTitle,
                          remoteURL: url.absoluteString,
                          kind: .series)
    }

    /// Ganze Staffel: alles, was noch nicht in der Warteschlange steht.
    private func ladeStaffel(_ folgen: [SeriesInfoResponse.Episode]) {
        for episode in folgen where eintrag(episode) == nil {
            lade(episode)
        }
    }

    /// Folgt auf die laufende Folge die nächste im Serienverlauf?
    /// Sucht über Staffelgrenzen hinweg weiter, damit der Abspann-Sprung
    /// auch am Ende einer Staffel funktioniert.
    private func naechsteEpisode() -> (url: URL, titel: String)? {
        guard let aktuelleId = playingEpisodeId else { return nil }

        let alle = seasonKeys.flatMap { key in
            (info?.episodes?[key] ?? [])
                .sorted { ($0.episode_num ?? 0) < ($1.episode_num ?? 0) }
        }
        guard let index = alle.firstIndex(where: { $0.id == aktuelleId }),
              index + 1 < alle.count else { return nil }

        let naechste = alle[index + 1]
        guard let url = episodeURL(naechste) else { return nil }

        // Zustand umschalten, damit die Fortschritts-Sicherung beim Verlassen
        // auf der neuen Folge landet.
        playingEpisodeId = naechste.id
        playingTitle = naechste.displayTitle
        return (url, naechste.displayTitle)
    }

    @ViewBuilder
    private func downloadSymbol(_ episode: SeriesInfoResponse.Episode) -> some View {
        if let eintrag = eintrag(episode) {
            if eintrag.isFinished {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else if let fehler = eintrag.errorText, !fehler.isEmpty {
                Image(systemName: "exclamationmark.circle")
                    .foregroundStyle(.orange)
            } else if eintrag.bytesTotal == nil {
                ProgressView()
            } else {
                // Fortschritt als Ring: 0…1
                ProgressView(value: eintrag.progress)
                    .progressViewStyle(.circular)
            }
        } else {
            Image(systemName: "arrow.down.circle")
                .foregroundStyle(.tint)
        }
    }
}
