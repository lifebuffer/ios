import SwiftUI

struct AboutView: View {
    let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    let buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"

    var body: some View {
        Form {
            Section {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.blue)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("LifeBuffer")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("Track your life, one activity at a time")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.leading, 8)
                    Spacer()
                }
                .padding(.vertical, 8)
            }

            Section(header: Text("Version")) {
                HStack {
                    Text("Version")
                    Spacer()
                    Text("\(appVersion) (\(buildNumber))")
                        .foregroundColor(.secondary)
                }

                HStack {
                    Text("iOS Requirement")
                    Spacer()
                    Text("iOS 17.0+")
                        .foregroundColor(.secondary)
                }
            }

            Section(header: Text("Features")) {
                FeatureRow(icon: "mic.fill", title: "Voice Recording", description: "Quick activity logging with voice")
                FeatureRow(icon: "timer", title: "Time Tracking", description: "Track time spent on activities")
                FeatureRow(icon: "folder", title: "Contexts", description: "Organize activities by context")
                FeatureRow(icon: "arrow.triangle.2.circlepath", title: "Offline Sync", description: "Work offline, sync when connected")
                FeatureRow(icon: "lock.shield", title: "Privacy First", description: "Your data is encrypted and secure")
            }

            Section(header: Text("Links")) {
                Link(destination: URL(string: "https://lifebuffer.com/privacy")!) {
                    HStack {
                        Label("Privacy Policy", systemImage: "lock")
                            .foregroundColor(.primary)
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Link(destination: URL(string: "https://lifebuffer.com/terms")!) {
                    HStack {
                        Label("Terms of Service", systemImage: "doc.text")
                            .foregroundColor(.primary)
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Link(destination: URL(string: "https://lifebuffer.com/support")!) {
                    HStack {
                        Label("Support", systemImage: "questionmark.circle")
                            .foregroundColor(.primary)
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }

            Section(footer: Text("Made with ❤️ for productivity enthusiasts")) {
                EmptyView()
            }
        }
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.body)
                .foregroundColor(.blue)
                .frame(width: 25, height: 25)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body)
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    NavigationStack {
        AboutView()
    }
}