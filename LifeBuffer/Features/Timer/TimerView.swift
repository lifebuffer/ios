import SwiftUI
import SwiftData

struct TimerView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) private var modelContext
    @StateObject private var timerManager = TimerManager.shared

    var body: some View {
        VStack(spacing: 24) {
            // Compact Header
            HStack {
                Button("Cancel") {
                    cancelTimer()
                }
                .font(.body)
                .foregroundColor(.secondary)

                Spacer()

                Text("Timer")
                    .font(.headline)
                    .fontWeight(.semibold)

                Spacer()

                Button("Done") {
                    dismiss()
                }
                .font(.body)
                .foregroundColor(.customAccent)
            }
            .padding(.horizontal)

            Divider()

            // Activity Info (Compact)
            if let activity = timerManager.currentActivity {
                VStack(spacing: 8) {
                    Text(activity.title)
                        .font(.title2)
                        .fontWeight(.semibold)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)

                    if let context = activity.context {
                        HStack(spacing: 4) {
                            Text(context.icon)
                                .font(.body)
                            Text(context.name)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(.horizontal)
            }

            // Compact Timer Display
            VStack(spacing: 16) {
                Text(timerManager.formattedTime())
                    .font(.system(size: 48, weight: .light, design: .monospaced))
                    .foregroundColor(.primary)

                // Status indicator with Dynamic Island notice
                VStack(spacing: 4) {
                    HStack {
                        Image(systemName: timerManager.isRunning ? "play.fill" : "pause.fill")
                            .foregroundColor(timerManager.isRunning ? .green : .orange)
                            .font(.caption)
                        Text(timerManager.isRunning ? "Running" : "Paused")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    if #available(iOS 16.1, *) {
                        Text("Timer runs in Dynamic Island")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }

            // Previous Time (if any)
            if let activity = timerManager.currentActivity, activity.timeInMinutes > 0 {
                Text("Previously: \(activity.formattedTime)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Compact Control Buttons
            HStack(spacing: 32) {
                Button(action: toggleTimer) {
                    VStack(spacing: 6) {
                        Image(systemName: timerManager.isRunning ? "pause.circle.fill" : "play.circle.fill")
                            .font(.system(size: 44))
                            .foregroundColor(timerManager.isRunning ? .orange : .green)
                        Text(timerManager.isRunning ? "Pause" : "Resume")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Button(action: completeTimer) {
                    VStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 44))
                            .foregroundColor(.customAccent)
                        Text("Complete")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }

            Spacer()

            // Dynamic Island tip
            if #available(iOS 16.1, *) {
                VStack(spacing: 4) {
                    Text("💡 Tip")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.customAccent)
                    Text("Timer continues in background and shows in Dynamic Island")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal)
            }
        }
        .padding(.vertical)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(.regularMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.adaptiveBorder(.light), lineWidth: 0.5)
        )
        .padding()
        .background(Color.black.opacity(0.1))
        .onAppear {
            // Timer is now managed by TimerManager, no need to start here
        }
    }

    private func toggleTimer() {
        if timerManager.isRunning {
            timerManager.pauseTimer()
        } else {
            timerManager.resumeTimer()
        }
    }

    private func completeTimer() {
        guard let activity = timerManager.currentActivity else { return }

        // Stop the timer and update the activity
        timerManager.stopTimer()

        // Mark as pending for sync and save locally
        activity.syncStatus = .pending
        try? modelContext.save()

        // Immediately sync to server
        Task {
            let syncEngine = SyncEngine(modelContext: modelContext)
            do {
                try await syncEngine.syncSingleActivity(activity)
                print("TimerView: Successfully synced timer completion to server")
            } catch {
                print("TimerView: Failed to sync timer completion: \(error)")
                // Activity remains marked as pending and will sync later
            }
        }

        appState.isShowingTimer = false
        dismiss()
    }

    private func cancelTimer() {
        timerManager.resetTimer()
        appState.isShowingTimer = false
        dismiss()
    }
}

#Preview {
    TimerView()
        .environmentObject(AppState())
}