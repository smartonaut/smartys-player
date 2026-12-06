import Foundation

/// Kanal- und Gruppenverwaltung für alle drei Bereiche.
///
/// Ohne das muss man bei 8000 Sendern durch eine einzige Liste scrollen.
/// Hier liegen: Sortierung, Favoriten, ausgeblendete Gruppen und die
/// Reihenfolge der Gruppen — getrennt für Live, Filme und Serien.
///
/// Sichtbarkeit läuft über **Gruppennamen**, weil Xtream für Live, VOD und
/// Serien getrennte Kategorie-IDs vergibt, die Gruppen aber gleich heißen.
/// Die Reihenfolge dagegen braucht die IDs des jeweiligen Bereichs.
@MainActor
final class ChannelPrefs: ObservableObject {
    /// Die drei Bereiche mit eigenen Kategorien.
    enum Scope: String, CaseIterable, Identifiable {
        case live, vod, series
        var id: String { rawValue }
        var label: String {
            switch self {
            case .live: return "Live"
            case .vod: return "Filme"
            case .series: return "Serien"
            }
        }
    }

    enum SortMode: String, CaseIterable, Identifiable {
        case number, name
        var id: String { rawValue }
        var label: String {
            switch self {
            case .number: return "Sendernummer"
            case .name: return "Name"
            }
        }
    }

    private static let kSort = "live.sortMode"
    private static let kAsc = "live.ascending"
    private static let kGroup = "live.groupByCategory"
    private static let kFav = "live.favorites"
    private static let kHiddenCats = "live.hiddenCategories"
    private static let kHiddenNames = "hidden.groupNames"
    private static let kOrder = "live.categoryOrder"
    private static let kVodOrder = "vod.categoryOrder"
    private static let kSeriesOrder = "series.categoryOrder"

    @Published var sortMode: SortMode {
        didSet { UserDefaults.standard.set(sortMode.rawValue, forKey: Self.kSort) }
    }
    @Published var ascending: Bool {
        didSet { UserDefaults.standard.set(ascending, forKey: Self.kAsc) }
    }
    @Published var groupByCategory: Bool {
        didSet { UserDefaults.standard.set(groupByCategory, forKey: Self.kGroup) }
    }
    @Published var favorites: Set<Int> {
        didSet { UserDefaults.standard.set(Array(favorites), forKey: Self.kFav) }
    }
    /// Ausgeblendete Live-Gruppen (IDs) — für die Senderliste.
    @Published var hiddenCategories: Set<String> {
        didSet { UserDefaults.standard.set(Array(hiddenCategories), forKey: Self.kHiddenCats) }
    }
    /// Ausgeblendete Gruppen nach **Namen** — wirkt in allen drei Bereichen.
    @Published var hiddenGroupNames: Set<String> {
        didSet { UserDefaults.standard.set(Array(hiddenGroupNames), forKey: Self.kHiddenNames) }
    }
    /// Eigene Reihenfolge der Live-Gruppen (vorn = oben).
    @Published var categoryOrder: [String] {
        didSet { UserDefaults.standard.set(categoryOrder, forKey: Self.kOrder) }
    }
    @Published var vodCategoryOrder: [String] {
        didSet { UserDefaults.standard.set(vodCategoryOrder, forKey: Self.kVodOrder) }
    }
    @Published var seriesCategoryOrder: [String] {
        didSet { UserDefaults.standard.set(seriesCategoryOrder, forKey: Self.kSeriesOrder) }
    }

    init() {
        let d = UserDefaults.standard
        sortMode = SortMode(rawValue: d.string(forKey: Self.kSort) ?? "") ?? .number
        ascending = d.object(forKey: Self.kAsc) as? Bool ?? true
        groupByCategory = d.object(forKey: Self.kGroup) as? Bool ?? true
        favorites = Set((d.array(forKey: Self.kFav) as? [Int]) ?? [])
        hiddenCategories = Set((d.array(forKey: Self.kHiddenCats) as? [String]) ?? [])
        hiddenGroupNames = Set((d.array(forKey: Self.kHiddenNames) as? [String]) ?? [])
        categoryOrder = (d.array(forKey: Self.kOrder) as? [String]) ?? []
        vodCategoryOrder = (d.array(forKey: Self.kVodOrder) as? [String]) ?? []
        seriesCategoryOrder = (d.array(forKey: Self.kSeriesOrder) as? [String]) ?? []
    }

    // MARK: Favoriten

    func isFavorite(_ stream: LiveStream) -> Bool { favorites.contains(stream.stream_id) }

    func toggleFavorite(_ stream: LiveStream) {
        if favorites.contains(stream.stream_id) {
            favorites.remove(stream.stream_id)
        } else {
            favorites.insert(stream.stream_id)
        }
    }

    // MARK: Sichtbarkeit

    func isCategoryHidden(_ id: String) -> Bool { hiddenCategories.contains(id) }

    /// Gilt für Live, Filme und Serien gleichermaßen.
    func isGroupNameHidden(_ name: String) -> Bool { hiddenGroupNames.contains(name) }

    func toggleCategory(_ id: String) {
        if hiddenCategories.contains(id) {
            hiddenCategories.remove(id)
        } else {
            hiddenCategories.insert(id)
        }
    }

    /// Blendet Gruppen eines Bereichs aus (oder wieder ein).
    func setHidden(_ categories: [Category], hidden: Bool, scope: Scope) {
        for category in categories {
            if hidden {
                hiddenGroupNames.insert(category.category_name)
                if scope == .live { hiddenCategories.insert(category.category_id) }
            } else {
                hiddenGroupNames.remove(category.category_name)
                if scope == .live { hiddenCategories.remove(category.category_id) }
            }
        }
    }

    // MARK: Reihenfolge

    func order(for scope: Scope) -> [String] {
        switch scope {
        case .live: return categoryOrder
        case .vod: return vodCategoryOrder
        case .series: return seriesCategoryOrder
        }
    }

    func saveOrder(_ ids: [String], scope: Scope = .live) {
        switch scope {
        case .live: categoryOrder = ids
        case .vod: vodCategoryOrder = ids
        case .series: seriesCategoryOrder = ids
        }
    }

    /// Gruppen in der vom Nutzer festgelegten Reihenfolge.
    /// Nicht einsortierte Gruppen hängen alphabetisch hinten dran.
    func orderedCategories(_ categories: [Category], scope: Scope = .live) -> [Category] {
        let ids = order(for: scope)
        guard !ids.isEmpty else {
            return categories.sorted {
                $0.category_name.localizedStandardCompare($1.category_name) == .orderedAscending
            }
        }
        let rank = Dictionary(uniqueKeysWithValues: ids.enumerated().map { ($1, $0) })
        return categories.sorted { a, b in
            let ra = rank[a.category_id] ?? Int.max
            let rb = rank[b.category_id] ?? Int.max
            if ra != rb { return ra < rb }
            return a.category_name.localizedStandardCompare(b.category_name) == .orderedAscending
        }
    }

    // MARK: Sortieren

    func sorted(_ streams: [LiveStream]) -> [LiveStream] {
        let result: [LiveStream]
        switch sortMode {
        case .number:
            result = streams.sorted {
                ($0.num ?? $0.stream_id) < ($1.num ?? $1.stream_id)
            }
        case .name:
            result = streams.sorted {
                $0.name.localizedStandardCompare($1.name) == .orderedAscending
            }
        }
        return ascending ? result : result.reversed()
    }
}
