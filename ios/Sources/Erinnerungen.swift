import Foundation
import UserNotifications

/// Eine geplante Sendungs-Erinnerung.
struct Erinnerung: Codable, Identifiable, Equatable {
    var id: String          // Kanal + Startzeit — eindeutig je Sendung
    var titel: String
    var sender: String
    var start: Date
    var vorlaufMinuten: Int

    var feuerzeit: Date { start.addingTimeInterval(-Double(vorlaufMinuten) * 60) }
}

/// Erinnerungen für Sendungen: „Gleich läuft …", X Minuten vorher.
///
/// Läuft über lokale Mitteilungen (`UNUserNotificationCenter`) — funktioniert
/// also auch, wenn die App im Hintergrund oder geschlossen ist. Aufnahmen
/// timergesteuert zu starten geht auf iOS nicht (das System beendet
/// Hintergrundarbeit), eine Erinnerung dagegen schon.
@MainActor
final class ErinnerungenStore: ObservableObject {
    @Published private(set) var geplant: [Erinnerung] = []

    private let speicherKey = "erinnerungen.v1"
    private let center = UNUserNotificationCenter.current()

    init() {
        laden()
        aufraeumen()
    }

    // MARK: Berechtigung

    func berechtigungAnfragen() async -> Bool {
        let einstellungen = await center.notificationSettings()
        switch einstellungen.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied:
            return false
        default:
            return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        }
    }

    // MARK: Planen

    /// Legt eine Erinnerung an. Gibt `false` zurück, wenn der Zeitpunkt schon
    /// vorbei ist oder die Berechtigung fehlt.
    @discardableResult
    func plane(titel: String, sender: String, start: Date, vorlaufMinuten: Int = 15) async -> Bool {
        guard await berechtigungAnfragen() else { return false }

        let erinnerung = Erinnerung(
            id: "\(sender)|\(Int(start.timeIntervalSince1970))",
            titel: titel,
            sender: sender,
            start: start,
            vorlaufMinuten: vorlaufMinuten
        )
        guard erinnerung.feuerzeit > Date() else { return false }

        let inhalt = UNMutableNotificationContent()
        inhalt.title = "Gleich: \(titel)"
        inhalt.body = "\(sender) · \(uhrzeit(start))"
        inhalt.sound = .default

        var komponenten = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute],
                                                         from: erinnerung.feuerzeit)
        komponenten.second = 0

        let auslöser = UNCalendarNotificationTrigger(dateMatching: komponenten, repeats: false)
        let anfrage = UNNotificationRequest(identifier: erinnerung.id,
                                           content: inhalt,
                                           trigger: auslöser)
        do {
            try await center.add(anfrage)
        } catch {
            return false
        }

        geplant.removeAll { $0.id == erinnerung.id }
        geplant.append(erinnerung)
        geplant.sort { $0.start < $1.start }
        sichern()
        return true
    }

    func abbrechen(_ id: String) {
        center.removePendingNotificationRequests(withIdentifiers: [id])
        geplant.removeAll { $0.id == id }
        sichern()
    }

    func istGeplant(sender: String, start: Date) -> Bool {
        let id = "\(sender)|\(Int(start.timeIntervalSince1970))"
        return geplant.contains { $0.id == id }
    }

    // MARK: Speicher

    private func laden() {
        guard let daten = UserDefaults.standard.data(forKey: speicherKey),
              let liste = try? JSONDecoder().decode([Erinnerung].self, from: daten) else { return }
        geplant = liste.sorted { $0.start < $1.start }
    }

    private func sichern() {
        guard let daten = try? JSONEncoder().encode(geplant) else { return }
        UserDefaults.standard.set(daten, forKey: speicherKey)
    }

    /// Vergangene Erinnerungen still entfernen.
    private func aufraeumen() {
        let jetzt = Date()
        let offen = geplant.filter { $0.start > jetzt.addingTimeInterval(-60) }
        if offen.count != geplant.count {
            geplant = offen
            sichern()
        }
    }

    private func uhrzeit(_ datum: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: datum)
    }
}
