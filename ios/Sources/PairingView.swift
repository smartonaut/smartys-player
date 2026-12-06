import SwiftUI
import UIKit

/// Kopplung des Geräts am Panel und Entsperren der verschlüsselten Lines.
struct PairingView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var securityPassword = ""

    /// Deep-Link ins Panel — Player-ID und Pairing-Passwort sind vorausgefüllt,
    /// damit die Line ohne Abtippen am Handy angelegt werden kann.
    private var panelPairURL: URL? {
        var comps = URLComponents(string: "https://panel.smartys.tech/pair")
        comps?.queryItems = [
            URLQueryItem(name: "mac", value: PanelIdentity.playerId),
            URLQueryItem(name: "pw", value: PanelIdentity.pairingPassword),
        ]
        return comps?.url
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Player-ID") {
                        Text(PanelIdentity.playerId)
                            .font(.system(.footnote, design: .monospaced))
                            .textSelection(.enabled)
                    }
                    LabeledContent("Pairing-Passwort") {
                        Text(PanelIdentity.pairingPassword)
                            .font(.system(.footnote, design: .monospaced))
                            .textSelection(.enabled)
                    }
                } header: {
                    Text("Schritt 1 — Gerätedaten")
                } footer: {
                    Text("Diese beiden Werte identifizieren das Gerät am Panel. Die Player-ID bindet die verschlüsselte Line an dieses Gerät.")
                }

                Section {
                    if let url = panelPairURL {
                        Link(destination: url) {
                            Label("Panel öffnen — Daten vorausgefüllt", systemImage: "safari")
                        }
                        Button {
                            UIPasteboard.general.string = url.absoluteString
                        } label: {
                            Label("Link kopieren", systemImage: "doc.on.doc")
                        }
                    }
                } header: {
                    Text("Schritt 2 — Line im Panel anlegen")
                } footer: {
                    Text("Öffnet panel.smartys.tech mit Player-ID und Pairing-Passwort. Dort einloggen, Sicherheits-Passwort setzen und die Line für dieses Gerät anlegen.")
                }

                Section {
                    Button {
                        Task { await app.pairWithPanel() }
                    } label: {
                        HStack {
                            Spacer()
                            if app.isLoading { ProgressView() } else { Text("Jetzt koppeln").fontWeight(.semibold) }
                            Spacer()
                        }
                    }
                    .disabled(app.isLoading)
                } header: {
                    Text("Schritt 3 — Line ins Gerät holen")
                } footer: {
                    Text("Erst nach Schritt 2 sinnvoll: holt die verschlüsselte Line vom Panel.")
                }

                if app.pendingUnlock != nil {
                    Section {
                        SecureField("Sicherheits-Passwort", text: $securityPassword)
                        Button("Lines entsperren") {
                            app.unlock(with: securityPassword)
                        }
                        .disabled(securityPassword.isEmpty)
                    } header: {
                        Text("Verschlüsselte Lines")
                    } footer: {
                        Text("Die Line ist mit AES-256-GCM geschützt (PBKDF2-SHA256, 310.000 Runden). Ohne das richtige Passwort bleibt sie unlesbar.")
                    }
                }

                if let error = app.errorText {
                    Section {
                        Text(error).foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Panel-Kopplung")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fertig") { dismiss() }
                }
            }
            .onChange(of: app.creds == nil) { _, isLoggedOut in
                if !isLoggedOut { dismiss() }
            }
        }
    }
}

#Preview {
    PairingView().environmentObject(AppState())
}
