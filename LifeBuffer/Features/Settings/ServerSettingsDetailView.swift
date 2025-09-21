import SwiftUI

struct ServerSettingsDetailView: View {
    @State private var serverURL = UserDefaults.standard.string(forKey: "serverURL") ?? "https://api.lifebuffer.com"
    @State private var clientId = UserDefaults.standard.string(forKey: "clientId") ?? "01996c08-ef96-7150-818a-7ec2fe43b4a4"
    @State private var testingConnection = false
    @State private var connectionStatus: String?
    @State private var showingChangeAlert = false

    var body: some View {
        Form {
            Section(header: Text("Server Configuration")) {
                HStack {
                    Text("Current Server")
                        .font(.callout)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(serverURL)
                        .font(.callout)
                        .foregroundColor(.primary)
                        .lineLimit(1)
                }

                TextField("Server URL", text: $serverURL)
                    .keyboardType(.URL)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
            }

            Section(header: Text("OAuth Configuration")) {
                HStack {
                    Text("Current Client ID")
                        .font(.callout)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(clientId)
                        .font(.callout)
                        .foregroundColor(.primary)
                        .lineLimit(1)
                }

                TextField("OAuth Client ID", text: $clientId)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
            }

            Section {
                HStack {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundColor(.orange)
                    Text("Changing server will sign you out and clear all local data")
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
                Button(action: { showingChangeAlert = true }) {
                    HStack {
                        Spacer()
                        Text("Save & Restart")
                            .foregroundColor(.blue)
                        Spacer()
                    }
                }
                .disabled(serverURL == UserDefaults.standard.string(forKey: "serverURL") &&
                         clientId == UserDefaults.standard.string(forKey: "clientId"))
            }
        }
        .navigationTitle("Server Settings")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Change Server", isPresented: $showingChangeAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Change", role: .destructive) {
                saveAndRestart()
            }
        } message: {
            Text("This will sign you out and clear all local data. Are you sure?")
        }
    }

    func testConnection() {
        testingConnection = true
        connectionStatus = nil

        // Simulate API test
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            testingConnection = false
            connectionStatus = "Success: Connected to server"
        }
    }

    func saveAndRestart() {
        UserDefaults.standard.set(serverURL, forKey: "serverURL")
        UserDefaults.standard.set(clientId, forKey: "clientId")
        // In a real app, this would trigger a sign out and data clear
    }
}

#Preview {
    NavigationStack {
        ServerSettingsDetailView()
    }
}