import SwiftUI
import SwiftData

struct SyncSettingsView: View {
    @Query private var activities: [Activity]
    @Query private var contexts: [Context]
    @Query private var days: [Day]
    @State private var isSyncing = false
    @State private var lastSyncTime = UserDefaults.standard.object(forKey: "lastSyncTime") as? Date

    private var pendingSyncItems: (activities: Int, contexts: Int, days: Int) {
        let pendingActivities = activities.filter { $0.syncStatus == .pending }.count
        let pendingContexts = contexts.filter { $0.syncStatus == .pending }.count
        let pendingDays = days.filter { $0.syncStatus == .pending }.count
        return (pendingActivities, pendingContexts, pendingDays)
    }

    var body: some View {
        Form {
            Section(header: Text("Sync Status")) {
                HStack {
                    Text("Last Sync")
                        .font(.body)
                    Spacer()
                    if let lastSync = lastSyncTime {
                        Text(formatDate(lastSync))
                            .font(.callout)
                            .foregroundColor(.secondary)
                    } else {
                        Text("Never")
                            .font(.callout)
                            .foregroundColor(.secondary)
                    }
                }

                HStack {
                    Text("Sync Status")
                        .font(.body)
                    Spacer()
                    if isSyncing {
                        ProgressView()
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    }
                }
            }

            Section(header: Text("Pending Items")) {
                SyncItemRow(
                    title: "Activities",
                    count: pendingSyncItems.activities,
                    icon: "checkmark.circle"
                )
                SyncItemRow(
                    title: "Contexts",
                    count: pendingSyncItems.contexts,
                    icon: "folder"
                )
                SyncItemRow(
                    title: "Day Notes",
                    count: pendingSyncItems.days,
                    icon: "calendar"
                )
            }

            Section {
                Button(action: performSync) {
                    HStack {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .foregroundColor(.blue)
                        Text("Sync Now")
                            .foregroundColor(.blue)
                        Spacer()
                        if isSyncing {
                            ProgressView()
                                .scaleEffect(0.8)
                        }
                    }
                }
                .disabled(isSyncing)
            }

            Section(header: Text("Sync Settings")) {
                Toggle(isOn: .constant(true)) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Auto Sync")
                            .font(.body)
                        Text("Sync when app opens and every 5 minutes")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Toggle(isOn: .constant(true)) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Background Sync")
                            .font(.body)
                        Text("Sync in background when possible")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .navigationTitle("Sync Status")
        .navigationBarTitleDisplayMode(.inline)
    }

    func performSync() {
        isSyncing = true

        // Simulate sync
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            isSyncing = false
            lastSyncTime = Date()
            UserDefaults.standard.set(lastSyncTime, forKey: "lastSyncTime")
        }
    }

    func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

struct SyncItemRow: View {
    let title: String
    let count: Int
    let icon: String

    var body: some View {
        HStack {
            Image(systemName: icon)
                .font(.body)
                .foregroundColor(count > 0 ? .orange : .green)
                .frame(width: 25)
            Text(title)
                .font(.body)
            Spacer()
            if count > 0 {
                Text("\(count) pending")
                    .font(.callout)
                    .foregroundColor(.orange)
            } else {
                Text("Synced")
                    .font(.callout)
                    .foregroundColor(.green)
            }
        }
    }
}

#Preview {
    NavigationStack {
        SyncSettingsView()
            .modelContainer(for: [Activity.self, Context.self, Day.self], inMemory: true)
    }
}