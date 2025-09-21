import SwiftUI
import LocalAuthentication

struct SecuritySettingsView: View {
    @State private var useFaceID = UserDefaults.standard.bool(forKey: "useFaceID")
    @State private var lockOnBackground = UserDefaults.standard.bool(forKey: "lockOnBackground")
    @State private var autoLockTime = UserDefaults.standard.integer(forKey: "autoLockTime")
    @State private var biometricType: LABiometryType = .none

    let autoLockOptions = [
        (0, "Immediately"),
        (1, "After 1 minute"),
        (5, "After 5 minutes"),
        (15, "After 15 minutes"),
        (-1, "Never")
    ]

    var body: some View {
        Form {
            Section(header: Text("Biometric Authentication")) {
                Toggle(isOn: $useFaceID) {
                    HStack {
                        Image(systemName: biometricIcon)
                            .foregroundColor(.blue)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(biometricName)
                                .font(.body)
                            Text("Use biometric authentication to unlock app")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .onChange(of: useFaceID) { newValue in
                    UserDefaults.standard.set(newValue, forKey: "useFaceID")
                    if newValue {
                        authenticateWithBiometrics()
                    }
                }
            }

            Section(header: Text("Auto-Lock")) {
                Toggle(isOn: $lockOnBackground) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Lock on Background")
                            .font(.body)
                        Text("Require authentication when returning to app")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .onChange(of: lockOnBackground) { newValue in
                    UserDefaults.standard.set(newValue, forKey: "lockOnBackground")
                }

                if lockOnBackground {
                    Picker("Auto-lock After", selection: $autoLockTime) {
                        ForEach(autoLockOptions, id: \.0) { option in
                            Text(option.1).tag(option.0)
                        }
                    }
                    .onChange(of: autoLockTime) { newValue in
                        UserDefaults.standard.set(newValue, forKey: "autoLockTime")
                    }
                }
            }

            Section(header: Text("Data Protection")) {
                HStack {
                    Image(systemName: "lock.shield")
                        .foregroundColor(.green)
                        .frame(width: 25)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("End-to-End Encryption")
                            .font(.body)
                        Text("Your data is encrypted on device")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                }

                HStack {
                    Image(systemName: "key")
                        .foregroundColor(.blue)
                        .frame(width: 25)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Secure Token Storage")
                            .font(.body)
                        Text("Authentication tokens stored in Keychain")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                }
            }
        }
        .navigationTitle("Security")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            checkBiometricType()
        }
    }

    private var biometricIcon: String {
        switch biometricType {
        case .faceID:
            return "faceid"
        case .touchID:
            return "touchid"
        default:
            return "lock"
        }
    }

    private var biometricName: String {
        switch biometricType {
        case .faceID:
            return "Face ID"
        case .touchID:
            return "Touch ID"
        default:
            return "Biometric Authentication"
        }
    }

    private func checkBiometricType() {
        let context = LAContext()
        var error: NSError?

        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            biometricType = context.biometryType
        }
    }

    private func authenticateWithBiometrics() {
        let context = LAContext()
        var error: NSError?

        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "Enable biometric authentication") { success, _ in
                DispatchQueue.main.async {
                    if !success {
                        useFaceID = false
                        UserDefaults.standard.set(false, forKey: "useFaceID")
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        SecuritySettingsView()
    }
}