import SwiftUI

/// Gruppen-Verwaltung für Live, Filme und Serien.
///
/// Zwei getrennte Dinge, die vorher vermischt waren:
///   * **Markieren** (Kreis links) = welche Gruppen du bearbeiten willst
///   * **Sichtbar/Ausgeblendet** (Auge rechts) = was in den Listen erscheint
///
/// Unten stehen die beiden Aktionen für alle markierten Gruppen. Sie wirken
/// sofort, „Fertig" schließt nur. Reihenfolge und Sichtbarkeit werden pro
/// Bereich (Live / Filme / Serien) getrennt gespeichert.
struct GroupPickerView: View {
    @EnvironmentObject private var app: AppState
    @EnvironmentObject private var prefs: ChannelPrefs
    @Environment(\.dismiss) private var dismiss

    @State private var scope: ChannelPrefs.Scope = .live
    @State private var selection: Set<String> = []
    @State private var items: [Category] = []
    @State private var seriesCategories: [Category] = []
    @State private var search = ""
    @State private var editMode: EditMode = .inactive

    init(startScope: ChannelPrefs.Scope = .live) {
        _scope = State(initialValue: startScope)
    }

    /// Senderzahl pro Gruppe — nur im Live-Bereich aussagekräftig.
    private var counts: [String: Int] {
        Dictionary(grouping: app.streams, by: { $0.category_id ?? "" }).mapValues { $0.count }
    }

    private var basisKategorien: [Category] {
        switch scope {
        case .live: return app.categories
        case .vod: return app.vodCategories
        case .series: return seriesCategories
        }
    }

    private var shownItems: [Category] {
        guard !search.isEmpty else { return items }
        return items.filter { $0.category_name.localizedCaseInsensitiveContains(search) }
    }

    private func istAusgeblendet(_ category: Category) -> Bool {
        if prefs.isGroupNameHidden(category.category_name) { return true }
        return scope == .live && prefs.isCategoryHidden(category.category_id)
    }

    /// Markierte Gruppen, die gerade sichtbar sind → kann man ausblenden.
    private var markierteSichtbare: [Category] {
        shownItems.filter { selection.contains($0.category_id) && !istAusgeblendet($0) }
    }

    /// Markierte Gruppen, die ausgeblendet sind → kann man einblenden.
    private var markierteAusgeblendete: [Category] {
        shownItems.filter { selection.contains($0.category_id) && istAusgeblendet($0) }
    }

    private var hiddenCount: Int {
        items.filter { istAusgeblendet($0) }.count
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Bereich", selection: $scope) {
                        ForEach(ChannelPrefs.Scope.allCases) { s in
                            Text(s.label).tag(s)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowInsets(EdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12))
                }

                Section {
                    if items.isEmpty {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("Gruppen werden geladen …")
                                .foregroundStyle(.secondary)
                        }
                    }
                    ForEach(shownItems) { category in
                        let hidden = istAusgeblendet(category)
                        let marked = selection.contains(category.category_id)

                        HStack(spacing: 12) {
                            Button {
                                if marked {
                                    selection.remove(category.category_id)
                                } else {
                                    selection.insert(category.category_id)
                                }
                            } label: {
                                Image(systemName: marked ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(marked ? Color.accentColor : .secondary)
                            }
                            .buttonStyle(.plain)

                            Button {
                                withAnimation { toggleVisibility(category) }
                            } label: {
                                HStack(spacing: 12) {
                                    Text(category.category_name)
                                        .strikethrough(hidden)
                                        .foregroundStyle(hidden ? .secondary : .primary)
                                    Spacer()
                                    if scope == .live {
                                        Text("\(counts[category.category_id] ?? 0)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Image(systemName: hidden ? "eye.slash" : "eye")
                                        .foregroundStyle(hidden ? .secondary : Color.accentColor)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .onMove { source, destination in
                        items.move(fromOffsets: source, toOffset: destination)
                        // Ziehen legt die Reihenfolge dieses Bereichs fest
                        prefs.saveOrder(items.map(\.category_id), scope: scope)
                    }
                } header: {
                    Text("\(items.count - hiddenCount) von \(items.count) Gruppen sichtbar")
                } footer: {
                    Text(editMode.isEditing
                         ? "Am Griff rechts ziehen, um die Reihenfolge zu ändern."
                         : "Kreis links = markieren. Auge rechts oder Tippen auf den Namen = ein-/ausblenden.")
                }
            }
            .searchable(text: $search, prompt: "Gruppe suchen")
            .environment(\.editMode, $editMode)
            .navigationTitle("Gruppen")
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) { aktionsLeiste }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button {
                            selection = Set(shownItems.map(\.category_id))
                        } label: {
                            Label("Alle markieren", systemImage: "checkmark.circle")
                        }
                        Button {
                            selection.removeAll()
                        } label: {
                            Label("Markierung aufheben", systemImage: "circle")
                        }
                        if scope == .live {
                            Button {
                                selection = Set(app.streams.compactMap(\.category_id))
                            } label: {
                                Label("Nur belegte Gruppen", systemImage: "line.3.horizontal.decrease.circle")
                            }
                        }
                        Divider()
                        Button {
                            items = basisKategorien.sorted {
                                $0.category_name.localizedStandardCompare($1.category_name) == .orderedAscending
                            }
                            prefs.saveOrder(items.map(\.category_id), scope: scope)
                        } label: {
                            Label("Nach Name sortieren", systemImage: "textformat.abc")
                        }
                        if scope == .live {
                            Button {
                                items = basisKategorien.sorted {
                                    (counts[$0.category_id] ?? 0) > (counts[$1.category_id] ?? 0)
                                }
                                prefs.saveOrder(items.map(\.category_id), scope: scope)
                            } label: {
                                Label("Nach Sendernzahl sortieren", systemImage: "number")
                            }
                        }
                        Divider()
                        Button(role: .destructive) {
                            prefs.saveOrder([], scope: scope)
                            items = basisKategorien.sorted {
                                $0.category_name.localizedStandardCompare($1.category_name) == .orderedAscending
                            }
                        } label: {
                            Label("Reihenfolge zurücksetzen", systemImage: "arrow.counterclockwise")
                        }
                    } label: {
                        Text("Auswahl")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 12) {
                        Button(editMode.isEditing ? "Fertig" : "Sortieren") {
                            withAnimation {
                                editMode = editMode.isEditing ? .inactive : .active
                            }
                        }
                        Button("OK") {
                            prefs.saveOrder(items.map(\.category_id), scope: scope)
                            dismiss()
                        }
                        .fontWeight(.semibold)
                    }
                }
            }
            .task {
                // Film- und Seriengruppen liegen nicht immer schon vor
                if app.vodCategories.isEmpty { await app.loadVodCategories() }
                if seriesCategories.isEmpty { seriesCategories = await app.seriesCategories() }
                ladeItems()
            }
            .onChange(of: scope) { _, _ in
                selection.removeAll()
                search = ""
                ladeItems()
            }
        }
    }

    private func ladeItems() {
        items = prefs.orderedCategories(basisKategorien, scope: scope)
    }

    /// Einzelne Gruppe umschalten. Live pflegt zusätzlich die IDs.
    private func toggleVisibility(_ category: Category) {
        if scope == .live {
            let wirdAusgeblendet = !istAusgeblendet(category)
            prefs.toggleCategory(category.category_id)
            if wirdAusgeblendet {
                prefs.hiddenGroupNames.insert(category.category_name)
            } else {
                prefs.hiddenGroupNames.remove(category.category_name)
                prefs.hiddenCategories.remove(category.category_id)
            }
        } else {
            prefs.setHidden([category], hidden: !istAusgeblendet(category), scope: scope)
        }
    }

    /// Die eigentliche Ausblenden/Einblenden-Aktion — groß, eindeutig, unten.
    private var aktionsLeiste: some View {
        VStack(spacing: 8) {
            Text(selection.isEmpty
                 ? "Gruppen mit dem Kreis links markieren"
                 : "\(selection.count) markiert")
                .font(.footnote)
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                Button {
                    withAnimation {
                        prefs.setHidden(markierteSichtbare, hidden: true, scope: scope)
                        selection.removeAll()
                    }
                } label: {
                    Label("Ausblenden", systemImage: "eye.slash")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
                .disabled(markierteSichtbare.isEmpty)

                Button {
                    withAnimation {
                        prefs.setHidden(markierteAusgeblendete, hidden: false, scope: scope)
                        selection.removeAll()
                    }
                } label: {
                    Label("Einblenden", systemImage: "eye")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(markierteAusgeblendete.isEmpty)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.bar)
    }
}

#Preview {
    GroupPickerView()
        .environmentObject(AppState())
        .environmentObject(ChannelPrefs())
}
