import SwiftUI
import UIKit

struct RootView: View {
    @EnvironmentObject private var app: AppState
    @EnvironmentObject private var parental: ParentalControl

    var body: some View {
        Group {
            if app.creds == nil {
                LoginView()
            } else if parental.needsUnlock() {
                PinGate(title: "PIN eingeben", subtitle: "Kindersicherung ist aktiv") {
                    parental.unlockedThisSession = true
                }
            } else {
                TabView {
                    ChannelListView()
                        .tabItem { Label("Live", systemImage: "tv") }

                    VodListView()
                        .tabItem { Label("Filme", systemImage: "film") }

                    SeriesListView()
                        .tabItem { Label("Serien", systemImage: "rectangle.stack") }

                    DownloadsView()
                        .tabItem { Label("Downloads", systemImage: "arrow.down.circle") }

                    AccountView()
                        .tabItem { Label("Konto", systemImage: "person.crop.circle") }
                }
            }
        }
    }
}

/// PIN-Abfrage — wird für die App-Sperre und einzelne gesperrte Sender benutzt.
struct PinGate: View {
    var title: String = "PIN eingeben"
    var subtitle: String? = nil
    var onSuccess: () -> Void
    var onCancel: (() -> Void)? = nil

    @EnvironmentObject private var parental: ParentalControl
    @State private var pin = ""
    @State private var errorText: String?
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "lock.fill")
                .font(.system(size: 40))
                .foregroundStyle(.tint)

            Text(title).font(.title3.weight(.semibold))
            if let subtitle {
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }

            SecureField("PIN", text: $pin)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .multilineTextAlignment(.center)
                .font(.title2.monospacedDigit())
                .padding()
                .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                .frame(maxWidth: 220)
                .focused($focused)

            if let errorText {
                Text(errorText).font(.caption).foregroundStyle(.red)
            }

            Button {
                if parental.verify(pin) {
                    pin = ""
                    errorText = nil
                    onSuccess()
                } else {
                    errorText = "Falscher PIN"
                    pin = ""
                }
            } label: {
                Text("Entsperren").frame(maxWidth: 220)
            }
            .buttonStyle(.borderedProminent)
            .disabled(pin.count < 4)

            if let onCancel {
                Button("Abbrechen") { onCancel() }
                    .font(.caption)
            }

            Spacer()
        }
        .padding(.top, 60)
        .padding(24)
        .onAppear { focused = true }
    }
}

struct AccountView: View {
    @EnvironmentObject private var app: AppState
    @EnvironmentObject private var downloads: DownloadsStore
    @EnvironmentObject private var parental: ParentalControl
    @EnvironmentObject private var epg: XmltvEpg
    @EnvironmentObject private var profiles: ProfileStore
    @EnvironmentObject private var recorder: Recorder

    @State private var pinInput = ""
    @State private var pinConfirm = ""
    @State private var pinMessage: String?
    @State private var showPinForm = false
    @State private var disablePin = ""
    @State private var newProfileName = ""

    private var downloadedCount: Int {
        downloads.items.filter { downloads.isDownloaded($0) }.count
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Panel") {
                    LabeledContent("Adresse", value: app.creds?.normalizedHost ?? "—")
                    LabeledContent("Benutzer", value: app.creds?.username ?? "—")
                }

                Section {
                    if parental.isEnabled {
                        LabeledContent("Status", value: "aktiv")
                        ForEach(parental.lockedChannels.sorted(), id: \.self) { id in
                            let name = app.streams.first { $0.stream_id == id }?.name ?? "Sender \(id)"
                            HStack {
                                Text(name)
                                Spacer()
                                Button {
                                    parental.toggleLock(channelId: id)
                                } label: {
                                    Image(systemName: "lock.open")
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                        if !showPinForm {
                            SecureField("PIN zum Ausschalten", text: $disablePin)
                            Button("Kindersicherung ausschalten", role: .destructive) {
                                if parental.disable(pin: disablePin) {
                                    pinMessage = "Kindersicherung ausgeschaltet"
                                    disablePin = ""
                                } else {
                                    pinMessage = "PIN falsch"
                                }
                            }
                        }
                    }

                    if !parental.isEnabled || showPinForm {
                        SecureField("Neuer PIN (min. 4 Ziffern)", text: $pinInput)
                            .keyboardType(.numberPad)
                        SecureField("PIN wiederholen", text: $pinConfirm)
                            .keyboardType(.numberPad)
                        Button("PIN speichern und Sperre aktivieren") {
                            if pinInput.count < 4 {
                                pinMessage = "PIN braucht mindestens 4 Ziffern"
                            } else if pinInput != pinConfirm {
                                pinMessage = "Die PINs stimmen nicht überein"
                            } else if parental.setPin(pinInput) {
                                pinMessage = "Kindersicherung aktiv"
                                pinInput = ""
                                pinConfirm = ""
                                showPinForm = false
                            }
                        }
                    }

                    if let pinMessage {
                        Text(pinMessage).font(.caption).foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Kindersicherung")
                } footer: {
                    Text("Sperrt FSK-18-Sender und einzelne Kanäle. Der PIN wird nur als Hash gespeichert. Einzelne Sender sperrst du in der Live-Liste über das Menü.")
                }

                Section("Programm (EPG)") {
                    LabeledContent("Status", value: epg.isReady ? "geladen" : (epg.status ?? "nicht geladen"))
                    Button("Jetzt aktualisieren") {
                        Task { await app.ensureEpgLoaded(epg, force: true) }
                    }
                    Button("EPG-Cache löschen", role: .destructive) {
                        epg.clearCache()
                    }
                }

                Section {
                    ForEach(profiles.profiles) { profile in
                        Button {
                            if let creds = profiles.creds(for: profile.id) {
                                profiles.setActive(profile.id)
                                app.switchLine(to: creds)
                            } else if let current = app.creds {
                                // Profil ohne Line: aktuelle Line übernehmen
                                profiles.setCreds(current, for: profile.id)
                                profiles.setActive(profile.id)
                            }
                        } label: {
                            HStack {
                                Circle()
                                    .fill(Color(hex: profile.colorHex) ?? .accentColor)
                                    .frame(width: 10, height: 10)
                                Text(profile.name)
                                Spacer()
                                if profiles.activeId == profile.id {
                                    Image(systemName: "checkmark")
                                } else if !profiles.hasCreds(for: profile.id) {
                                    Text("ohne Line").font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button("Aktuelle Line hinterlegen") {
                                if let current = app.creds {
                                    profiles.setCreds(current, for: profile.id)
                                }
                            }
                            Button("Profil löschen", role: .destructive) {
                                profiles.remove(profile.id)
                            }
                        }
                    }

                    HStack {
                        TextField("Neues Profil", text: $newProfileName)
                        Button("Anlegen") {
                            let name = newProfileName.trimmingCharacters(in: .whitespaces)
                            guard !name.isEmpty else { return }
                            let profile = profiles.add(name: name)
                            if let current = app.creds {
                                profiles.setCreds(current, for: profile.id)
                            }
                            newProfileName = ""
                        }
                        .buttonStyle(.borderless)
                    }
                } header: {
                    Text("Profile")
                } footer: {
                    Text("Jedes Profil kann eine eigene Line haben. Antippen aktiviert, lange drücken zeigt weitere Optionen.")
                }

                Section("Aufnahmen") {
                    LabeledContent("Gespeichert", value: "\(recorder.recordings().count)")
                    if let message = recorder.message {
                        Text(message).font(.caption).foregroundStyle(.secondary)
                    }
                }

                Section("Speicher") {
                    LabeledContent("Downloads", value: "\(downloadedCount) gespeichert")
                    LabeledContent("Weiterschauen", value: "\(resumeCount) Titel")
                }

                Section {
                    Button("Abmelden", role: .destructive) { app.logout() }
                }

                Section {
                    let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1.0"
                    let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
                    Text("Smartys Player \(short) · Build \(build)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Konto")
            // Tastatur: Auf dem iPhone schiebt sie sich über die Tab-Leiste,
            // dann kommt man aus dem Konto-Tab nicht mehr heraus. Deshalb
            // „Fertig" direkt über der Tastatur und Wegwischen per Scroll.
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Fertig") {
                        UIApplication.shared.sendAction(
                            #selector(UIResponder.resignFirstResponder),
                            to: nil, from: nil, for: nil
                        )
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    @EnvironmentObject private var resume: ResumeStore
    private var resumeCount: Int { resume.positions.count }
}

#Preview {
    RootView()
        .environmentObject(AppState())
        .environmentObject(DownloadsStore())
        .environmentObject(ParentalControl())
}
