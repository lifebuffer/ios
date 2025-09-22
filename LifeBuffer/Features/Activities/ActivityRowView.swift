import SwiftUI
import SwiftData

struct ActivityRowView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) var colorScheme
    let activity: Activity
    @State private var isShowingDetail = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                // Status/Timer Button
                Button(action: toggleStatus) {
                    statusIcon
                        .font(.title2)
                        .frame(width: 30, height: 30)
                }

                // Title and Context
                VStack(alignment: .leading, spacing: 4) {
                    Text(activity.title)
                        .font(.headline)
                        .lineLimit(1)

                    HStack(spacing: 8) {
                        if let context = activity.context {
                            HStack(spacing: 4) {
                                Text(context.icon)
                                    .font(.caption)
                                Text(context.name)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }

                        if activity.timeInMinutes > 0 {
                            Text("• \(activity.formattedTime)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }

                Spacer()

                // Timer Button
                if activity.activityStatus != .done {
                    Button(action: startTimer) {
                        Image(systemName: "play.fill")
                            .font(.body)
                            .foregroundColor(.customAccent)
                    }
                }
            }

            // Notes preview
            if let notes = activity.notes, !notes.isEmpty {
                Text(notes)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
        }
        .padding()
        .background(Color.adaptiveCardBackground(colorScheme))
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.adaptiveBorder(colorScheme), lineWidth: 0.5)
        )
        .onTapGesture {
            isShowingDetail = true
        }
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                deleteActivity()
            } label: {
                Label("Delete", systemImage: "trash")
            }

            Button {
                isShowingDetail = true
            } label: {
                Label("Edit", systemImage: "pencil")
            }
            .tint(.customAccent)
        }
        .sheet(isPresented: $isShowingDetail) {
            ActivityDetailView(activity: activity, date: activity.date)
        }
    }

    private var statusIcon: some View {
        Group {
            switch activity.activityStatus {
            case .new:
                Image(systemName: "circle")
                    .foregroundColor(.gray)
            case .inProgress:
                Image(systemName: "arrow.right.circle")
                    .foregroundColor(.orange)
            case .done:
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
            }
        }
    }

    private func toggleStatus() {
        withAnimation {
            switch activity.activityStatus {
            case .new:
                activity.activityStatus = .inProgress
            case .inProgress:
                activity.activityStatus = .done
            case .done:
                activity.activityStatus = .new
            }
            activity.updatedAt = Date()
            activity.syncStatus = .pending
        }

        // Immediately sync status change to server
        Task {
            let syncEngine = SyncEngine(modelContext: modelContext)
            do {
                try await syncEngine.syncSingleActivity(activity)
                print("ActivityRowView: Successfully synced status change to server")
            } catch {
                print("ActivityRowView: Failed to sync status change: \(error)")
                // Activity remains marked as pending and will sync later
            }
        }
    }

    private func startTimer() {
        activity.activityStatus = .inProgress
        activity.updatedAt = Date()
        activity.syncStatus = .pending
        appState.startTimer(for: activity)

        // Immediately sync status change to server
        Task {
            let syncEngine = SyncEngine(modelContext: modelContext)
            do {
                try await syncEngine.syncSingleActivity(activity)
                print("ActivityRowView: Successfully synced timer start to server")
            } catch {
                print("ActivityRowView: Failed to sync timer start: \(error)")
                // Activity remains marked as pending and will sync later
            }
        }
    }

    private func deleteActivity() {
        withAnimation {
            activity.deletedAt = Date()
            activity.updatedAt = Date()
            activity.syncStatus = .pending
        }

        // Immediately sync deletion to server
        Task {
            let syncEngine = SyncEngine(modelContext: modelContext)
            do {
                try await syncEngine.syncSingleActivity(activity)
                print("ActivityRowView: Successfully synced deletion to server")
            } catch {
                print("ActivityRowView: Failed to sync deletion: \(error)")
                // Activity remains marked as pending and will sync later
            }
        }
    }
}