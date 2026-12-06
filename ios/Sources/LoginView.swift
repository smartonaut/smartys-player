import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var app: AppState

    @State private var host = ""
    @State private var username = ""
    @State private var password = ""
    @State private var showPairing = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("http://panel.example.com:8080", text: $host)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Benutzername", text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("Passwort", text: $password)
                } header: {
                    Text("Panel-Zugang")
                } footer: {
                    Text("Der Player enthält keine Senderliste. Er verbindet sich ausschließlich mit dem Panel, dessen Zugang du hier einträgst.")
                }

                if let error = app.errorText {
                    Section {
                        Text(error).foregroundStyle(.red)
                    }
                }

                Section {
                    Button {
                        Task { await app.login(host: host, user: username, pass: password) }
                    } label: {
                        HStack {
                            Spacer()
                            if app.isLoading {
                                ProgressView()
                            } else {
                                Text("Verbinden").fontWeight(.semibold)
                            }
                            Spacer()
                        }
                    }
                    .disabled(host.isEmpty || username.isEmpty || password.isEmpty || app.isLoading)

                    Button {
                        showPairing = true
                    } label: {
                        Label("Stattdessen mit Panel koppeln", systemImage: "qrcode")
                    }
                }
            }
            .navigationTitle("Smartys Player")
            .sheet(isPresented: $showPairing) {
                PairingView().environmentObject(app)
            }
        }
    }
}

#Preview {
    LoginView().environmentObject(AppState())
}
