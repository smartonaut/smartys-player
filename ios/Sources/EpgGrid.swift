import SwiftUI

/// EPG-Raster: Zeitachse waagerecht, Sender untereinander.
///
/// Vorbild: `EpgGrid.kt`. Bewusst einfach gehalten — ein gemeinsamer
/// Scrollbereich für beide Achsen, damit die Zeiten bündig bleiben.
struct EpgGrid: View {
    let streams: [LiveStream]

    @EnvironmentObject private var app: AppState
    @EnvironmentObject private var epg: XmltvEpg
    @Environment(\.dismiss) private var dismiss

    /// Breite einer Minute in Punkten.
    private let pxPerMinute: CGFloat = 3.2
    private let rowHeight: CGFloat = 62
    private let nameWidth: CGFloat = 132
    private let windowHours = 6

    @State private var start: Date = EpgGrid.roundToHour(Date())

    private var end: Date { start.addingTimeInterval(TimeInterval(windowHours * 3600)) }
    private var totalWidth: CGFloat { CGFloat(windowHours * 60) * pxPerMinute }

    private var hourMarks: [Date] {
        stride(from: 0, through: windowHours, by: 1).map {
            start.addingTimeInterval(TimeInterval($0 * 3600))
        }
    }

    private static func roundToHour(_ date: Date) -> Date {
        let calendar = Calendar.current
        var comps = calendar.dateComponents([.year, .month, .day, .hour], from: date)
        comps.minute = 0
        comps.second = 0
        return calendar.date(from: comps) ?? date
    }

    private func x(for date: Date) -> CGFloat {
        CGFloat(date.timeIntervalSince(start) / 60) * pxPerMinute
    }

    private func timeLabel(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    var body: some View {
        NavigationStack {
            ScrollView([.horizontal, .vertical]) {
                VStack(alignment: .leading, spacing: 0) {
                    header

                    ForEach(streams) { stream in
                        row(for: stream)
                        Divider()
                    }
                }
            }
            .navigationTitle("Programm")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        start = Self.roundToHour(Date())
                    } label: {
                        Label("Jetzt", systemImage: "clock.arrow.circlepath")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fertig") { dismiss() }
                }
            }
            .overlay {
                if !epg.isReady {
                    ContentUnavailableView {
                        Label("Kein Programm", systemImage: "calendar.badge.clock")
                    } description: {
                        Text(epg.status ?? "EPG wird noch geladen.")
                    } actions: {
                        Button("Jetzt laden") {
                            Task { await app.ensureEpgLoaded(epg) }
                        }
                    }
                }
            }
        }
    }

    /// Wird von außen gesetzt (AppState liefert die XMLTV-Adresse).
    var epgSource: String?

    private var header: some View {
        HStack(spacing: 0) {
            Color.clear.frame(width: nameWidth, height: 28)
            ZStack(alignment: .topLeading) {
                Color.clear.frame(width: totalWidth, height: 28)
                ForEach(hourMarks, id: \.self) { mark in
                    Text(timeLabel(mark))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .offset(x: x(for: mark) + 4)
                }
            }
        }
        .padding(.bottom, 2)
    }

    private func row(for stream: LiveStream) -> some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text(DisplayTitle.clean(stream.name))
                    .font(.caption.weight(.semibold))
                    .lineLimit(2)
                if let num = stream.num {
                    Text("Nr. \(num)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: nameWidth, height: rowHeight, alignment: .leading)
            .padding(.trailing, 6)

            ZStack(alignment: .topLeading) {
                // Stundenraster als Hintergrund
                ForEach(hourMarks, id: \.self) { mark in
                    Rectangle()
                        .fill(Color.secondary.opacity(0.12))
                        .frame(width: 1, height: rowHeight)
                        .offset(x: x(for: mark))
                }

                ForEach(epg.programmes(channelId: stream.epg_channel_id,
                                       channelName: stream.name,
                                       from: start, to: end)) { programme in
                    let left = max(0, x(for: programme.start))
                    let right = min(totalWidth, x(for: programme.stop))
                    let width = max(24, right - left)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(programme.title)
                            .font(.caption2.weight(.medium))
                            .lineLimit(2)
                        Text("\(timeLabel(programme.start))–\(timeLabel(programme.stop))")
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 4)
                    .padding(.vertical, 3)
                    .frame(width: width, height: rowHeight, alignment: .topLeading)
                    .background(programme.isRunning(at: Date())
                                ? Color.accentColor.opacity(0.22)
                                : Color.secondary.opacity(0.10),
                                in: RoundedRectangle(cornerRadius: 5))
                    .offset(x: left)
                }
            }
            .frame(width: totalWidth, height: rowHeight, alignment: .topLeading)
        }
        .frame(height: rowHeight)
    }
}
