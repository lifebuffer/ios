import SwiftUI
import SwiftData

struct ProfileView: View {
    @EnvironmentObject var authManager: AuthenticationManager
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) var colorScheme
    @Query private var activities: [Activity]
    @Query private var contexts: [Context]
    @State private var showingSettings = false
    @State private var showingExport = false
    @State private var showingSignOutAlert = false

    private var stats: (totalActivities: Int, totalContexts: Int, totalTime: Int) {
        let activeActivities = activities.filter { $0.deletedAt == nil }
        let activeContexts = contexts.filter { $0.deletedAt == nil }
        let totalMinutes = activeActivities.reduce(0) { $0 + $1.timeInMinutes }
        return (activeActivities.count, activeContexts.count, totalMinutes)
    }

    var body: some View {
        NavigationStack {
            List {
                // User Info Section
                Section {
                    HStack {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.customAccent)

                        VStack(alignment: .leading, spacing: 4) {
                            if authManager.isLoading {
                                Text("Loading...")
                                    .font(.title2)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.secondary)
                            } else if let user = authManager.currentUser {
                                Text(user.name)
                                    .font(.title2)
                                    .fontWeight(.semibold)
                                Text(user.email)
                                    .font(.callout)
                                    .foregroundColor(.secondary)
                            } else {
                                Text("Profile not loaded")
                                    .font(.title2)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.orange)
                                Text("Tap refresh to load profile")
                                    .font(.callout)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.leading, 8)

                        Spacer()
                    }
                    .padding(.vertical, 8)
                }

                // Show error message if present
                if let errorMessage = authManager.errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }

                // Statistics Section
                Section(header: Text("Statistics")) {
                    StatRow(
                        icon: "checkmark.circle",
                        title: "Total Activities",
                        value: "\(stats.totalActivities)",
                        color: .green
                    )
                    StatRow(
                        icon: "folder",
                        title: "Total Contexts",
                        value: "\(stats.totalContexts)",
                        color: .customAccent
                    )
                    StatRow(
                        icon: "clock",
                        title: "Total Time",
                        value: formatTime(stats.totalTime),
                        color: .orange
                    )
                }

                // Appearance Section
                Section(header: Text("Appearance")) {
                    HStack {
                        Image(systemName: "paintpalette")
                            .font(.body)
                            .foregroundColor(.purple)
                            .frame(width: 30)

                        Text("Theme")
                            .font(.body)
                            .foregroundColor(.primary)

                        Spacer()

                        Menu {
                            ForEach(AppTheme.allCases, id: \.self) { theme in
                                Button(action: {
                                    themeManager.setTheme(theme)
                                }) {
                                    HStack {
                                        Text(theme.displayName)
                                        if themeManager.selectedTheme == theme {
                                            Image(systemName: "checkmark")
                                        }
                                    }
                                }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: themeManager.selectedTheme.icon)
                                    .font(.caption)
                                Text(themeManager.selectedTheme.displayName)
                                    .font(.body)
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.caption2)
                            }
                            .foregroundColor(.customAccent)
                        }
                    }
                }

                // Settings Section
                Section(header: Text("Settings")) {
                    NavigationLink(destination: ServerSettingsDetailView()) {
                        SettingRow(
                            icon: "server.rack",
                            title: "Server Settings",
                            color: .customAccent
                        )
                    }

                    NavigationLink(destination: NotificationSettingsView()) {
                        SettingRow(
                            icon: "bell",
                            title: "Notifications",
                            color: .red
                        )
                    }

                    NavigationLink(destination: SyncSettingsView()) {
                        SettingRow(
                            icon: "arrow.triangle.2.circlepath",
                            title: "Sync Status",
                            color: .green
                        )
                    }

                    NavigationLink(destination: SecuritySettingsView()) {
                        SettingRow(
                            icon: "faceid",
                            title: "Face ID & Security",
                            color: .purple
                        )
                    }
                }

                // Data Management Section
                Section(header: Text("Data")) {
                    Button(action: { showingExport = true }) {
                        SettingRow(
                            icon: "square.and.arrow.up",
                            title: "Export Data",
                            color: .indigo
                        )
                    }

                    NavigationLink(destination: AboutView()) {
                        SettingRow(
                            icon: "info.circle",
                            title: "About",
                            color: .gray
                        )
                    }
                }

                // Sign Out Section
                Section {
                    Button(action: { showingSignOutAlert = true }) {
                        HStack {
                            Spacer()
                            Text("Sign Out")
                                .foregroundColor(.red)
                            Spacer()
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.adaptiveBackground(colorScheme))
            .listRowBackground(Color.adaptiveQuaternaryBackground(colorScheme))
            .navigationTitle("Profile")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        Task {
                            await authManager.refreshUserProfile()
                        }
                    }) {
                        Image(systemName: "arrow.clockwise")
                    }
                    .disabled(authManager.isLoading)
                }
            }
        }
        .alert("Sign Out", isPresented: $showingSignOutAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Sign Out", role: .destructive) {
                authManager.signOut()
            }
        } message: {
            Text("Are you sure you want to sign out?")
        }
        .sheet(isPresented: $showingExport) {
            ExportDataView()
        }
    }

    private func formatTime(_ minutes: Int) -> String {
        let hours = minutes / 60
        let mins = minutes % 60
        if hours > 0 {
            return "\(hours)h \(mins)m"
        } else {
            return "\(mins)m"
        }
    }
}

struct StatRow: View {
    let icon: String
    let title: String
    let value: String
    let color: Color

    var body: some View {
        HStack {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
                .frame(width: 30)

            Text(title)
                .font(.body)

            Spacer()

            Text(value)
                .font(.headline)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
}

struct SettingRow: View {
    let icon: String
    let title: String
    let color: Color

    var body: some View {
        HStack {
            Image(systemName: icon)
                .font(.body)
                .foregroundColor(color)
                .frame(width: 30)

            Text(title)
                .font(.body)
                .foregroundColor(.primary)
        }
    }
}

#Preview {
    ProfileView()
        .environmentObject(AuthenticationManager())
        .modelContainer(for: [Activity.self, Context.self], inMemory: true)
}