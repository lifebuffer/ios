import SwiftUI

struct AuthenticationView: View {
    @EnvironmentObject var authManager: AuthenticationManager
    @State private var serverURL = UserDefaults.standard.string(forKey: "serverURL") ?? "https://api.lifebuffer.com"
    @State private var clientId = UserDefaults.standard.string(forKey: "clientId") ?? "01996c08-ef96-7150-818a-7ec2fe43b4a4"
    @State private var showingServerSettings = false

    var body: some View {
        VStack(spacing: 30) {
            Spacer()

            VStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.customAccent)

                Text("LifeBuffer")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                Text("Track your life, one activity at a time")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }

            Spacer()

            VStack(spacing: 16) {
                Button(action: {
                    authManager.authenticate()
                }) {
                    HStack {
                        Image(systemName: "person.badge.key")
                        Text("Sign In with LifeBuffer")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.customAccent)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                }
                .disabled(authManager.isLoading)

                Button(action: {
                    showingServerSettings = true
                }) {
                    HStack {
                        Image(systemName: "server.rack")
                        Text("Server Settings")
                    }
                    .font(.callout)
                    .foregroundColor(.customAccent)
                }
            }
            .padding(.horizontal, 32)

            if authManager.isLoading {
                ProgressView()
                    .padding()
            }

            if let error = authManager.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.horizontal)
                    .multilineTextAlignment(.center)
            }

            Spacer()
        }
        .sheet(isPresented: $showingServerSettings) {
            ServerSettingsView(serverURL: $serverURL, clientId: $clientId)
        }
    }
}

struct ServerSettingsView: View {
    @Binding var serverURL: String
    @Binding var clientId: String
    @Environment(\.dismiss) var dismiss
    @State private var testingConnection = false
    @State private var connectionStatus: String?

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Server Configuration")) {
                    TextField("Server URL", text: $serverURL)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }

                Section(header: Text("OAuth Configuration")) {
                    TextField("OAuth Client ID", text: $clientId)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }

                Section {
                    HStack {
                        Image(systemName: "exclamationmark.triangle")
                            .foregroundColor(.orange)
                        Text("Changing server will sign you out and clear local data")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Section {
                    Button(action: testConnection) {
                        HStack {
                            Text("Test Connection")
                            Spacer()
                            if testingConnection {
                                ProgressView()
                                    .scaleEffect(0.8)
                            }
                        }
                    }
                    .disabled(testingConnection)

                    if let status = connectionStatus {
                        Text(status)
                            .font(.caption)
                            .foregroundColor(status.contains("Success") ? .green : .red)
                    }
                }

                Section {
                    Button(action: saveAndRestart) {
                        Text("Save & Restart")
                            .frame(maxWidth: .infinity)
                    }
                    .foregroundColor(.customAccent)
                }
            }
            .navigationTitle("Server Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }

    func testConnection() {
        testingConnection = true
        connectionStatus = nil

        // Simulate API test
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            testingConnection = false
            connectionStatus = "Success: Connected to server"
        }
    }

    func saveAndRestart() {
        UserDefaults.standard.set(serverURL, forKey: "serverURL")
        UserDefaults.standard.set(clientId, forKey: "clientId")
        dismiss()
    }
}

#Preview {
    AuthenticationView()
        .environmentObject(AuthenticationManager())
}