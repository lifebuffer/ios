import SwiftUI
import SwiftData

struct TodayView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var authManager: AuthenticationManager
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) var colorScheme
    @Query private var activities: [Activity]
    @Query private var days: [Day]
    @State private var showingActivitySheet = false
    @State private var showingVoiceRecording = false
    @State private var dayNotes = ""
    @State private var isRefreshing = false

    private var todayActivities: [Activity] {
        let calendar = Calendar.current
        return activities.filter {
            calendar.isDate($0.date, inSameDayAs: appState.selectedDay) &&
            $0.deletedAt == nil
        }.sorted { $0.createdAt > $1.createdAt }
    }

    private var currentDay: Day? {
        days.first { Calendar.current.isDate($0.date, inSameDayAs: appState.selectedDay) }
    }

    private var stats: (done: Int, inProgress: Int, new: Int) {
        let done = todayActivities.filter { $0.activityStatus == .done }.count
        let inProgress = todayActivities.filter { $0.activityStatus == .inProgress }.count
        let new = todayActivities.filter { $0.activityStatus == .new }.count
        return (done, inProgress, new)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Date Navigation
                DateNavigationView()
                    .background(Color.adaptiveBackground(colorScheme))

                // Quick Stats
                QuickStatsView(stats: stats)
                    .background(Color.adaptiveBackground(colorScheme))

                // Action Buttons
                ActionButtonsView(
                    onVoice: { showingVoiceRecording = true },
                    onManual: { showingActivitySheet = true }
                )
                .background(Color.adaptiveBackground(colorScheme))

                // Activities List
                if todayActivities.isEmpty {
                    EmptyStateView()
                        .background(Color.adaptiveBackground(colorScheme))
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(todayActivities) { activity in
                                ActivityRowView(activity: activity)
                                    .padding(.horizontal)
                            }
                        }
                        .padding(.vertical)
                    }
                    .background(Color.adaptiveBackground(colorScheme))
                }

                // Day Notes
                DayNotesView(notes: $dayNotes)
                    .background(Color.adaptiveSecondaryBackground(colorScheme))
            }
            .background(Color.adaptiveBackground(colorScheme))
            .navigationBarHidden(true)
        }
        .sheet(isPresented: $showingActivitySheet) {
            ActivityDetailView(activity: nil, date: appState.selectedDay)
        }
        .sheet(isPresented: $showingVoiceRecording) {
            VoiceRecordingView()
        }
        .overlay(
            // Show timer as floating overlay instead of sheet
            Group {
                if appState.isShowingTimer {
                    TimerView()
                        .transition(.scale.combined(with: .opacity))
                        .zIndex(1)
                }
            }
        )
        .onAppear {
            loadDayNotes()

            // Debug: Add manual refresh capability
            print("TodayView: Appeared - found \(activities.count) activities")
        }
        .refreshable {
            // Refresh activities for the currently selected day
            let syncEngine = SyncEngine(modelContext: modelContext)
            await syncEngine.fetchActivitiesForDate(appState.selectedDay)
        }
    }

    private func loadDayNotes() {
        dayNotes = currentDay?.notes ?? ""
    }
}

struct DateNavigationView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.colorScheme) var colorScheme

    private var dateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM d, yyyy"
        return formatter
    }

    var body: some View {
        HStack {
            Button(action: appState.navigateToPreviousDay) {
                Image(systemName: "chevron.left")
                    .font(.title2)
                    .foregroundColor(.customAccent)
            }

            Spacer()

            Text(dateFormatter.string(from: appState.selectedDay))
                .font(.headline)
                .foregroundColor(.primary)

            Spacer()

            Button(action: appState.navigateToNextDay) {
                Image(systemName: "chevron.right")
                    .font(.title2)
                    .foregroundColor(.customAccent)
            }
        }
        .padding()
        .background(Color.adaptiveBackground(colorScheme))
        .overlay(
            Color.adaptiveBorder(colorScheme)
                .frame(height: 0.5),
            alignment: .bottom
        )
    }
}

struct QuickStatsView: View {
    let stats: (done: Int, inProgress: Int, new: Int)

    var body: some View {
        HStack(spacing: 24) {
            StatBadge(value: stats.done, label: "Done", color: .green)
            StatBadge(value: stats.inProgress, label: "In Progress", color: .orange)
            StatBadge(value: stats.new, label: "New", color: .customAccent)
        }
        .padding()
    }
}

struct StatBadge: View {
    let value: Int
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

struct ActionButtonsView: View {
    let onVoice: () -> Void
    let onManual: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            Button(action: onVoice) {
                Label("Voice", systemImage: "mic.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.customAccent)

            Button(action: onManual) {
                Label("Manual", systemImage: "plus")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(.customAccent)
        }
        .padding(.horizontal)
    }
}

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "tray")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            Text("No activities yet")
                .font(.title2)
                .foregroundColor(.secondary)
            Text("Tap + or Voice to add your first activity")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct DayNotesView: View {
    @Binding var notes: String
    @FocusState private var isFocused: Bool
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Day Notes")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.horizontal)

            TextField("Tap to add notes...", text: $notes, axis: .vertical)
                .padding(12)
                .background(Color.adaptiveQuaternaryBackground(colorScheme))
                .cornerRadius(8)
                .lineLimit(2...4)
                .padding(.horizontal)
                .focused($isFocused)
        }
        .padding(.vertical, 8)
        .background(Color.adaptiveSecondaryBackground(colorScheme))
    }
}

#Preview {
    TodayView()
        .environmentObject(AppState())
        .modelContainer(for: [Activity.self, Day.self], inMemory: true)
}