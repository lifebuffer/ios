import SwiftUI
import SwiftData

struct TimerView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var isRunning = true

    var body: some View {
        NavigationStack {
            VStack(spacing: 40) {
                Spacer()

                // Activity Title and Context
                if let activity = appState.timerActivity {
                    VStack(spacing: 8) {
                        Text(activity.title)
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)

                        if let context = activity.context {
                            HStack(spacing: 4) {
                                Text(context.icon)
                                    .font(.title2)
                                Text(context.name)
                                    .font(.headline)
                                    .foregroundColor(.secondary)
                            }
                        }

                        // Status indicator
                        Text("Status: \(activity.activityStatus.rawValue.capitalized)")
                            .font(.callout)
                            .foregroundColor(.secondary)
                    }
                }

                // Timer Display
                Text(appState.formattedTimerTime)
                    .font(.system(size: 60, weight: .light, design: .monospaced))
                    .foregroundColor(.primary)

                // Previous Time
                if let activity = appState.timerActivity, activity.timeInMinutes > 0 {
                    Text("Previously: \(activity.formattedTime)")
                        .font(.body)
                        .foregroundColor(.secondary)
                }

                Spacer()

                // Control Buttons
                HStack(spacing: 40) {
                    Button(action: toggleTimer) {
                        VStack(spacing: 8) {
                            Image(systemName: isRunning ? "pause.circle.fill" : "play.circle.fill")
                                .font(.system(size: 60))
                                .foregroundColor(isRunning ? .orange : .green)
                            Text(isRunning ? "Pause" : "Resume")
                                .font(.caption)
                        }
                    }

                    Button(action: completeTimer) {
                        VStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 60))
                                .foregroundColor(.blue)
                            Text("Complete")
                                .font(.caption)
                        }
                    }
                }

                Spacer()

                // Keyboard Shortcuts Info
                VStack(spacing: 8) {
                    HStack {
                        Text("Space:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("Play/Pause")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("Enter:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("Complete")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.bottom)
            }
            .navigationTitle("Timer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        cancelTimer()
                    }
                }
            }
        }
        .onAppear {
            if appState.activeTimer == nil {
                appState.startTimer(for: appState.timerActivity!)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)) { _ in
            // Pause when app goes to background
            if isRunning {
                appState.pauseTimer()
            }
        }
    }

    private func toggleTimer() {
        if isRunning {
            appState.pauseTimer()
        } else {
            if let activity = appState.timerActivity {
                appState.startTimer(for: activity)
            }
        }
        isRunning.toggle()
    }

    private func completeTimer() {
        guard let activity = appState.timerActivity else { return }

        // Stop the timer and update the activity
        appState.stopTimer()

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

        dismiss()
    }

    private func cancelTimer() {
        appState.pauseTimer()
        appState.timerActivity = nil
        appState.timerSeconds = 0
        dismiss()
    }
}

#Preview {
    TimerView()
        .environmentObject(AppState())
}