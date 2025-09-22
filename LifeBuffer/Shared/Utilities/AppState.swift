import Foundation
import SwiftUI
import Combine

class AppState: ObservableObject {
    @Published var selectedDay: Date = Date()
    @Published var isShowingActivityDetail = false
    @Published var selectedActivity: Activity?
    @Published var isShowingVoiceRecording = false
    @Published var isShowingTimer = false
    @Published var selectedTab = 0
    @Published var selectedContext: Context?
    @Published var searchText = ""

    // Timer is now managed by TimerManager
    private var timerManager: TimerManager {
        return TimerManager.shared
    }

    var timerActivity: Activity? {
        return timerManager.currentActivity
    }

    var timerSeconds: Int {
        return Int(timerManager.elapsedTime)
    }

    var formattedTimerTime: String {
        return timerManager.formattedTime()
    }

    func startTimer(for activity: Activity) {
        timerManager.startTimer(for: activity)
        isShowingTimer = true
    }

    func pauseTimer() {
        timerManager.pauseTimer()
    }

    func stopTimer() {
        timerManager.stopTimer()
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

}