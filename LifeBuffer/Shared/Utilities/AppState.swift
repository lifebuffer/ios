import Foundation
import SwiftUI
import Combine

class AppState: ObservableObject {
    @Published var selectedDay: Date = Date()
    @Published var isShowingActivityDetail = false
    @Published var selectedActivity: Activity?
    @Published var isShowingVoiceRecording = false
    @Published var isShowingTimer = false
    @Published var timerActivity: Activity?
    @Published var activeTimer: Timer?
    @Published var timerSeconds: Int = 0
    @Published var selectedTab = 0
    @Published var selectedContext: Context?
    @Published var searchText = ""

    func startTimer(for activity: Activity) {
        timerActivity = activity
        timerSeconds = 0
        isShowingTimer = true

        activeTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            self.timerSeconds += 1
        }
    }

    func pauseTimer() {
        activeTimer?.invalidate()
        activeTimer = nil
    }

    func stopTimer() {
        if let activity = timerActivity {
            let additionalMinutes = timerSeconds / 60
            activity.timeInMinutes += additionalMinutes
            activity.updatedAt = Date()
            activity.syncStatus = .pending
            print("AppState: Timer stopped - added \(additionalMinutes) minutes to '\(activity.title)' (total: \(activity.timeInMinutes) minutes)")
        }
        activeTimer?.invalidate()
        activeTimer = nil
        timerActivity = nil
        timerSeconds = 0
        isShowingTimer = false
    }

    func navigateToDate(_ date: Date) {
        selectedDay = Calendar.current.startOfDay(for: date)
    }

    func navigateToPreviousDay() {
        if let previousDay = Calendar.current.date(byAdding: .day, value: -1, to: selectedDay) {
            selectedDay = previousDay
        }
    }

    func navigateToNextDay() {
        if let nextDay = Calendar.current.date(byAdding: .day, value: 1, to: selectedDay) {
            selectedDay = nextDay
        }
    }

    func navigateToToday() {
        selectedDay = Calendar.current.startOfDay(for: Date())
    }

    var formattedTimerTime: String {
        let minutes = timerSeconds / 60
        let seconds = timerSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}