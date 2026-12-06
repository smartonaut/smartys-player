import SwiftUI

// MARK: - Filme (VOD)

struct VodListView: View {
    @EnvironmentObject private var app: AppState
    @EnvironmentObject private var downloads: DownloadsStore
    @EnvironmentObject private var prefs: ChannelPrefs

    @State private var category: String? = nil
    @State private var search = ""
    @State private var selected: VodStream?
    @State private var showGroups = false

    /// Gruppen, die im Live-Bereich ausgeblendet wurden, gelten auch hier —
    /// Filme und Serien haben eigene Kategorie-IDs, aber denselben Namen.
    private var hiddenCategoryIDs: Set<String> {
        Set(app.vodCategories.filter { prefs.isGroupNameHidden($0.category_name) }.map(\.category_id))
    }

    private var sichtbareKategorien: [Category] {
        prefs.orderedCategories(app.vodCategories, scope: .vod)
            .filter { !prefs.isGroupNameHidden($0.category_name) }
    }

    private var filtered: [VodStream] {
        let hidden = hiddenCategoryIDs
        let visible = app.vodStreams.filter { !hidden.contains($0.category_id ?? "") }
        guard !search.isEmpty else { return visible }
        return visible.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }

    private let columns = [GridItem(.adaptive(minimum: 110), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                if app.isLoading && app.vodStreams.isEmpty {
                    ProgressView("Lade Filme …").padding(.top, 60)
                } else {
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(filtered) { movie in
                            Button { selected = movie } label: {
                                MoviePoster(movie: movie)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 8)
                }
            }
            .navigationTitle("Filme")
            .searchable(text: $search, prompt: "Film suchen")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Menu {
                        Button("Alle Kategorien") { category = nil; Task { await app.loadVod(categoryId: nil) } }
                        ForEach(sichtbareKategorien) { cat in
                            Button(cat.category_name) {
                                category = cat.category_id
                                Task { await app.loadVod(categoryId: cat.category_id) }
                            }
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
                if app.vodStreams.isEmpty { await app.loadVod(categoryId: nil) }
            }
            .refreshable { await app.loadVod(categoryId: category) }
            .sheet(item: $selected) { movie in
                VodDetailView(movie: movie)
            }
            .sheet(isPresented: $showGroups) {
                GroupPickerView(startScope: .vod)
            }
        }
    }
}

private struct MoviePoster: View {
    let movie: VodStream

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            AsyncImage(url: URL(string: movie.stream_icon ?? "")) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                default:
                    Rectangle()
                        .fill(Color.secondary.opacity(0.15))
                        .overlay(Image(systemName: "film").foregroundStyle(.secondary))
                }
            }
            .frame(width: 110, height: 160)
            .clipShape(RoundedRectangle(cornerRadius: 8))

            Text(movie.name)
                .font(.caption)
                .lineLimit(2)
                .foregroundStyle(.primary)
        }
        .frame(width: 110, alignment: .leading)
    }
}

// MARK: - Film-Detail

struct VodDetailView: View {
    let movie: VodStream

    @EnvironmentObject private var app: AppState
    @EnvironmentObject private var downloads: DownloadsStore
    @EnvironmentObject private var resume: ResumeStore
    @EnvironmentObject private var tmdb: TmdbService
    @EnvironmentObject private var ratings: RatingsService
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var info: VodInfoResponse?
    @State private var meta: TmdbMovie?
    @State private var omdb: OmdbRatings?
    @State private var playingURL: URL?
    @State private var notice: String?

    /// Gespeicherte Position für diesen Film (0 = noch nichts gesehen).
    private var resumeKey: String { ResumeStore.movieKey(movie.stream_id) }
    private var savedPosition: Double { resume.position(for: resumeKey) }

    private func timecode(_ seconds: Double) -> String {
        let total = Int(seconds)
        let h = total / 3600, m = (total % 3600) / 60, s = total % 60
        return h > 0
            ? String(format: "%d:%02d:%02d", h, m, s)
            : String(format: "%d:%02d", m, s)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top, spacing: 14) {
                        AsyncImage(url: URL(string: info?.info?.movie_image ?? movie.stream_icon ?? "")) { phase in
                            switch phase {
                            case .success(let image): image.resizable().scaledToFit()
                            default: Rectangle().fill(Color.secondary.opacity(0.15))
                            }
                        }
                        .frame(width: 100, height: 148)
                        .clipShape(RoundedRectangle(cornerRadius: 8))

                        VStack(alignment: .leading, spacing: 6) {
                            Text(movie.name).font(.headline)
                            if let year = movie.year, !year.isEmpty {
                                Text(year).font(.subheadline).foregroundStyle(.secondary)
                            }
                            if let genre = info?.info?.genre, !genre.isEmpty {
                                Text(genre).font(.caption).foregroundStyle(.secondary)
                            }
                            Text((movie.container_extension ?? "mp4").uppercased())
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Color.secondary.opacity(0.15), in: Capsule())
                        }
                        Spacer()
                    }

                    if let plot = (meta?.overview).flatMap({ $0.isEmpty ? nil : $0 }) ?? info?.info?.plot, !plot.isEmpty {
                        Text(plot).font(.callout)
                    }

                    // Bewertung von TMDB (Nutzerdurchschnitt)
                    if let meta, let kurz = meta.bewertungText {
                        HStack(spacing: 6) {
                            Image(systemName: "star.fill")
                                .font(.caption)
                                .foregroundStyle(.orange)
                            Text(kurz)
                                .font(.subheadline.weight(.semibold))
                            Text("/ 10")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            if let anzahl = meta.vote_count, anzahl > 0 {
                                Text("· \(anzahl.formatted()) Stimmen")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                    }

                    // Zusatzbewertungen von OMDb: IMDb, Rotten Tomatoes, Metacritic
                    if let omdb, omdb.hatWerte {
                        HStack(spacing: 8) {
                            if let imdb = omdb.imdb {
                                bewertungsPlakette("IMDb", imdb, farbe: .yellow)
                            }
                            if let rt = omdb.rotten_tomatoes {
                                bewertungsPlakette("RT", rt, farbe: .red)
                            }
                            if let mc = omdb.metacritic {
                                bewertungsPlakette("MC", mc, farbe: .teal)
                            } else if let ms = omdb.metascore {
                                bewertungsPlakette("MC", ms, farbe: .teal)
                            }
                            Spacer()
                        }
                    }

                    // Weiterführende Quellen: IMDb direkt, Filmstarts über die Suche
                    HStack(spacing: 14) {
                        if let imdb = meta?.imdbURL {
                            Link(destination: imdb) {
                                Label("IMDb", systemImage: "arrow.up.right.square")
                                    .font(.caption)
                            }
                        }
                        if let suchURL = filmstartsSuche(movie.name) {
                            Link(destination: suchURL) {
                                Label("Filmstarts", systemImage: "arrow.up.right.square")
                                    .font(.caption)
                            }
                        }
                        Spacer()
                    }
                    .tint(.accentColor)

                    // Zusatz-Metadaten von TMDB (nur wenn vorhanden)
                    if let meta {
                        HStack(spacing: 10) {
                            if let runtime = meta.runtimeText {
                                Label(runtime, systemImage: "clock").font(.caption)
                            }
                            if let genre = meta.genreText {
                                Label(genre, systemImage: "theatermasks").font(.caption)
                            }
                        }
                        .foregroundStyle(.secondary)
                    }

                    if let notice {
                        Text(notice).font(.caption).foregroundStyle(.orange)
                    }

                    Button {
                        guard let url = app.vodURL(for: movie) else { return }
                        playingURL = url
                    } label: {
                        Label(savedPosition > 5 ? "Fortsetzen ab \(timecode(savedPosition))" : "Abspielen",
                              systemImage: savedPosition > 5 ? "play.circle.fill" : "play.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)

                    if savedPosition > 5 {
                        Button {
                            resume.clear(key: resumeKey)
                        } label: {
                            Label("Von vorn beginnen", systemImage: "gobackward")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .font(.caption)
                    }

                    // Trailer nur zeigen, wenn das Panel einen hinterlegt hat —
                    // entweder in der Filmliste oder im Detail-Objekt.
                    if let trailerURL = movie.trailerURL ?? VodStream.youtubeURL(info?.info?.trailer) {
                        Button {
                            openURL(trailerURL)
                        } label: {
                            Label("Trailer", systemImage: "play.rectangle")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }

                    Button {
                        guard let url = app.vodURL(for: movie) else { return }
                        downloads.enqueue(title: movie.name, remoteURL: url.absoluteString, kind: .movie)
                        notice = "Download gestartet — Fortschritt im Tab „Downloads\"."
                    } label: {
                        Label("Offline speichern", systemImage: "arrow.down.circle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                .padding(16)
            }
            .navigationTitle("Film")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fertig") { dismiss() }
                }
            }
            .task {
                async let infoTask = app.vodInfo(for: movie)
                async let metaTask = tmdb.movie(id: movie.tmdb)
                info = await infoTask
                meta = await metaTask
                // Bewertungen brauchen die IMDb-Kennung aus den TMDB-Daten
                omdb = await ratings.ratings(imdbId: meta?.imdb_id)
            }
            .fullScreenCover(item: Binding(
                get: { playingURL.map { URLBox(url: $0) } },
                set: { if $0 == nil { playingURL = nil } }
            )) { box in
                SimplePlayerView(url: box.url, title: movie.name, startAt: savedPosition) { position, duration in
                    resume.save(key: resumeKey, position: position, duration: duration)
                }
            }
        }
    }

    /// Kleine Plakette für eine Bewertungsquelle (IMDb / RT / MC).
    private func bewertungsPlakette(_ quelle: String, _ wert: String, farbe: Color) -> some View {
        HStack(spacing: 4) {
            Text(quelle)
                .font(.caption2.weight(.bold))
                .foregroundStyle(farbe)
            Text(wert)
                .font(.caption.monospacedDigit())
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(farbe.opacity(0.12), in: Capsule())
    }
}

/// Kleiner Wrapper, damit eine URL in `fullScreenCover(item:)` funktioniert.
struct URLBox: Identifiable {
    let url: URL
    var id: String { url.absoluteString }
}

// MARK: - Downloads (eigene Datei: DownloadsView.swift)

/// Suchlink zu filmstarts.de. Der Nutzer öffnet ihn selbst — die Suche ist
/// für automatische Abfragen per robots.txt gesperrt, ein menschlicher Klick
/// ist davon nicht betroffen.
func filmstartsSuche(_ titel: String) -> URL? {
    var komponenten = URLComponents(string: "https://www.filmstarts.de/suchen/")
    komponenten?.queryItems = [URLQueryItem(name: "q", value: titel)]
    return komponenten?.url
}

