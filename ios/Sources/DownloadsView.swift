import SwiftUI

struct DownloadsView: View {
    @EnvironmentObject private var downloads: DownloadsStore
    @State private var playing: URLBox?
    @State private var speicher: SpeicherInfo?

    var body: some View {
        NavigationStack {
            List {
                speicherSection

                if downloads.items.isEmpty {
                    ContentUnavailableView("Keine Downloads",
                                           systemImage: "arrow.down.circle",
                                           description: Text("Filme im Film-Detail über 'Offline speichern', Serien über den Pfeil an der Folge oder 'Staffel laden'."))
                } else {
                    ForEach(downloads.items) { entry in
                        HStack(spacing: 12) {
                            Button {
                                if downloads.isDownloaded(entry) {
                                    playing = URLBox(url: downloads.localURL(for: entry))
                                }
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(entry.title).lineLimit(1)
                                        Spacer()
                                        if downloads.isDownloaded(entry) {
                                            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                                        }
                                    }
                                    if let error = entry.errorText {
                                        Text(error).font(.caption2).foregroundStyle(.red)
                                    } else if !downloads.isDownloaded(entry) {
                                        ProgressView(value: entry.progress)
                                            .progressViewStyle(.linear)
                                        Text(groessenText(entry))
                                            .font(.caption2.monospacedDigit())
                                            .foregroundStyle(.secondary)
                                    } else {
                                        Text(downloads.dateiGroesse(entry).alsGroesse)
                                            .font(.caption2.monospacedDigit())
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            // Löschen je Eintrag — auch für fehlgeschlagene,
                            // die keine Datei haben und nur im Index stehen.
                            Button(role: .destructive) {
                                downloads.remove(entry)
                                aktualisiereSpeicher()
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundStyle(.red)
                                    .frame(width: 34, height: 34)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel("Löschen")
                        }
                        .swipeActions {
                            Button("Löschen", role: .destructive) {
                                downloads.remove(entry)
                                aktualisiereSpeicher()
                            }
                        }
                    }
                }
            }
            .navigationTitle("Downloads")
            .toolbar {
                if hatFehlgeschlagene {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(role: .destructive) {
                            for entry in downloads.items where entry.errorText != nil && !downloads.isDownloaded(entry) {
                                downloads.remove(entry)
                            }
                            aktualisiereSpeicher()
                        } label: {
                            Label("Fehlgeschlagene löschen", systemImage: "trash.slash")
                        }
                    }
                }
            }
            .task { aktualisiereSpeicher() }
            .onChange(of: downloads.items.count) { _, _ in aktualisiereSpeicher() }
            .refreshable { aktualisiereSpeicher() }
            .fullScreenCover(item: $playing) { box in
                SimplePlayerView(url: box.url, title: "Download")
            }
        }
    }

    // MARK: Speicher

    @ViewBuilder
    private var speicherSection: some View {
        if let speicher {
            Section("Speicher") {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Label("Frei", systemImage: "internaldrive")
                            .font(.subheadline)
                        Spacer()
                        Text("\(speicher.frei.alsGroesse) von \(speicher.gesamt.alsGroesse)")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(speicher.wirdKnapp ? .red : .secondary)
                    }

                    ProgressView(value: 1 - speicher.freiAnteil)
                        .tint(speicher.wirdKnapp ? .red : .accentColor)

                    HStack {
                        Text("Belegt")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(speicher.gesamt - speicher.frei) von \(speicher.gesamt)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }

                    if speicher.downloadsBelegt > 0 {
                        HStack {
                            Label("Davon Downloads", systemImage: "arrow.down.circle")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(speicher.downloadsBelegt.alsGroesse)
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }

                    if speicher.wirdKnapp {
                        Label("Wenig Speicher — weitere Downloads können fehlschlagen. Alte Einträge löschen hilft.",
                              systemImage: "exclamationmark.triangle.fill")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func aktualisiereSpeicher() {
        speicher = downloads.speicherInfo()
    }

    /// Gibt es Einträge, die nur noch als Leiche im Index stehen?
    private var hatFehlgeschlagene: Bool {
        downloads.items.contains { $0.errorText != nil && !downloads.isDownloaded($0) }
    }

    /// „1,2 GB von 3,4 GB", solange geladen wird.
    private func groessenText(_ entry: DownloadEntry) -> String {
        if let total = entry.bytesTotal, total > 0 {
            return "\(entry.bytesReceived.alsGroesse) von \(total.alsGroesse)"
        }
        return entry.bytesReceived.alsGroesse
    }
}
