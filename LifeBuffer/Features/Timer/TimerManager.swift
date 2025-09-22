import Foundation
import UIKit
import UserNotifications
import ActivityKit
import Combine
import SwiftData

class TimerManager: ObservableObject {
    static let shared = TimerManager()

    @Published var isRunning = false
    @Published var elapsedTime: TimeInterval = 0
    @Published var currentActivity: Activity?

    private var timer: Timer?
    private var liveActivityTimer: Timer?
    private var startTime: Date?
    private var pausedTime: TimeInterval = 0
    private var backgroundTask: UIBackgroundTaskIdentifier = .invalid
    private var currentLiveActivity: Any? // ActivityKit.Activity<TimerActivityAttributes>

    // UserDefaults keys
    private let startTimeKey = "timerStartTime"
    private let pausedTimeKey = "timerPausedTime"
    private let activityIdKey = "timerActivityId"
    private let isRunningKey = "timerIsRunning"

    private init() {
        setupNotifications()
        restoreTimerState()
    }

    // MARK: - Timer Control

    func startTimer(for activity: Activity) {
        currentActivity = activity
        startTime = Date()
        pausedTime = 0
        isRunning = true

        // Save state to UserDefaults
        saveTimerState()

        // Start UI timer
        startUITimer()

        // Start Live Activity timer for real-time updates
        startLiveActivityTimer()

        // Request background app refresh
        requestBackgroundRefresh()

        // Start Live Activity for Dynamic Island
        startLiveActivity()

        print("TimerManager: Started timer for '\(activity.title)'")
    }

    func pauseTimer() {
        guard isRunning else { return }

        if let start = startTime {
            pausedTime += Date().timeIntervalSince(start)
        }

        isRunning = false
        startTime = nil
        timer?.invalidate()
        timer = nil
        liveActivityTimer?.invalidate()
        liveActivityTimer = nil

        saveTimerState()
        updateLiveActivity()
        endBackgroundTask()

        print("TimerManager: Paused timer - total elapsed: \(formattedTime(pausedTime))")
    }

    func resumeTimer() {
        guard !isRunning else { return }

        startTime = Date()
        isRunning = true

        saveTimerState()
        startUITimer()
        startLiveActivityTimer()
        requestBackgroundRefresh()
        updateLiveActivity()

        print("TimerManager: Resumed timer")
    }

    func stopTimer() {
        guard let activity = currentActivity else { return }

        // Calculate total time
        let totalElapsed = getTotalElapsedTime()
        let additionalMinutes = Int(totalElapsed / 60)

        // Update activity
        activity.timeInMinutes += additionalMinutes
        activity.updatedAt = Date()
        activity.syncStatus = .pending

        // Reset timer state
        resetTimer()

        // End Live Activity
        endLiveActivity()

        print("TimerManager: Stopped timer - added \(additionalMinutes) minutes to '\(activity.title)'")
    }

    func resetTimer() {
        timer?.invalidate()
        timer = nil
        liveActivityTimer?.invalidate()
        liveActivityTimer = nil
        startTime = nil
        pausedTime = 0
        elapsedTime = 0
        isRunning = false
        currentActivity = nil

        // Clear UserDefaults
        clearTimerState()

        // End background task
        endBackgroundTask()

        // Cancel notifications
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    // MARK: - Background Support

    private func requestBackgroundRefresh() {
        backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "TimerTask") { [weak self] in
            self?.endBackgroundTask()
        }
    }

    private func endBackgroundTask() {
        if backgroundTask != .invalid {
            UIApplication.shared.endBackgroundTask(backgroundTask)
            backgroundTask = .invalid
        }
    }

    private func setupNotifications() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillResignActive),
            name: UIApplication.willResignActiveNotification,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidBecomeActive),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
    }

    @objc private func appWillResignActive() {
        if isRunning {
            saveTimerState()
            scheduleCompletionNotification()
        }
    }

    @objc private func appDidBecomeActive() {
        restoreTimerState()
        if isRunning {
            startUITimer()
            startLiveActivityTimer()
        }
    }

    private func scheduleCompletionNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Timer Active"
        content.body = "Your timer for '\(currentActivity?.title ?? "activity")' is running in the background"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 300, repeats: false) // 5 minutes
        let request = UNNotificationRequest(identifier: "timerBackground", content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request)
    }

    // MARK: - Live Activity (Dynamic Island)

    private func startLiveActivity() {
        guard let activity = currentActivity else {
            print("TimerManager: Cannot start Live Activity - no current activity")
            return
        }

        if #available(iOS 16.1, *) {
            // Check if Live Activities are supported
            print("TimerManager: Starting Live Activity for '\(activity.title)'")
            print("TimerManager: Live Activities enabled: \(ActivityAuthorizationInfo().areActivitiesEnabled)")

            let attributes = TimerActivityAttributes(activityTitle: activity.title)
            let initialState = TimerActivityAttributes.ContentState(
                elapsedTime: 0,
                isRunning: true,
                activityTitle: activity.title
            )

            do {
                // Set stale date 2 seconds in the future for automatic updates
                let staleDate = Date().addingTimeInterval(2)
                let liveActivity = try ActivityKit.Activity<TimerActivityAttributes>.request(
                    attributes: attributes,
                    content: ActivityKit.ActivityContent(state: initialState, staleDate: staleDate)
                )
                currentLiveActivity = liveActivity
                print("TimerManager: ✅ Successfully started Live Activity with ID: \(liveActivity.id)")
                print("TimerManager: Live Activity state: \(liveActivity.activityState)")
            } catch {
                print("TimerManager: ❌ Failed to start Live Activity: \(error)")
                print("TimerManager: Error details: \(error.localizedDescription)")
            }
        } else {
            print("TimerManager: Live Activities require iOS 16.1 or later")
        }
    }

    private func updateLiveActivity() {
        if #available(iOS 16.1, *) {
            guard let liveActivity = currentLiveActivity as? ActivityKit.Activity<TimerActivityAttributes> else {
                print("TimerManager: No Live Activity to update")
                return
            }

            let currentElapsed = getTotalElapsedTime()
            let updatedState = TimerActivityAttributes.ContentState(
                elapsedTime: currentElapsed,
                isRunning: isRunning,
                activityTitle: currentActivity?.title ?? "Timer"
            )

            print("TimerManager: Updating Live Activity - Time: \(updatedState.formattedTime), Running: \(isRunning)")

            Task {
                // Set stale date 2 seconds in the future for automatic updates
                let staleDate = Date().addingTimeInterval(2)
                await liveActivity.update(ActivityKit.ActivityContent(state: updatedState, staleDate: staleDate))
                print("TimerManager: ✅ Live Activity updated successfully")
            }
        }
    }

    private func endLiveActivity() {
        if #available(iOS 16.1, *) {
            guard let liveActivity = currentLiveActivity as? ActivityKit.Activity<TimerActivityAttributes> else { return }

            Task {
                await liveActivity.end(nil, dismissalPolicy: .immediate)
                currentLiveActivity = nil
                print("TimerManager: Ended Live Activity")
            }
        }
    }

    // MARK: - UI Timer

    private func startUITimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateElapsedTime()
        }
    }

    private func updateElapsedTime() {
        elapsedTime = getTotalElapsedTime()
    }

    // MARK: - Live Activity Timer

    private func startLiveActivityTimer() {
        liveActivityTimer?.invalidate()
        liveActivityTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            self?.updateLiveActivity()
        }

        // Enable background execution for Live Activity updates
        liveActivityTimer?.tolerance = 0.5

        // Add to run loop to ensure it continues in background
        if let timer = liveActivityTimer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    // MARK: - Time Calculations

    private func getTotalElapsedTime() -> TimeInterval {
        var total = pausedTime
        if let start = startTime {
            total += Date().timeIntervalSince(start)
        }
        return total
    }

    func formattedTime(_ time: TimeInterval = 0) -> String {
        let totalTime = time > 0 ? time : getTotalElapsedTime()
        let minutes = Int(totalTime) / 60
        let seconds = Int(totalTime) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    // MARK: - Persistence

    private func saveTimerState() {
        let defaults = UserDefaults.standard

        if let start = startTime {
            defaults.set(start, forKey: startTimeKey)
        } else {
            defaults.removeObject(forKey: startTimeKey)
        }

        defaults.set(pausedTime, forKey: pausedTimeKey)
        defaults.set(isRunning, forKey: isRunningKey)

        if let activityId = currentActivity?.persistentModelID {
            if let data = try? NSKeyedArchiver.archivedData(withRootObject: activityId, requiringSecureCoding: false) {
                defaults.set(data, forKey: activityIdKey)
            }
        }
    }

    private func restoreTimerState() {
        let defaults = UserDefaults.standard

        let wasRunning = defaults.bool(forKey: isRunningKey)
        pausedTime = defaults.double(forKey: pausedTimeKey)

        if let startDate = defaults.object(forKey: startTimeKey) as? Date {
            startTime = startDate
            isRunning = wasRunning

            // Calculate time that passed while app was closed
            if wasRunning {
                let additionalTime = Date().timeIntervalSince(startDate)
                pausedTime += additionalTime
                startTime = Date() // Reset start time to now
            }
        }

        // Try to restore activity reference (this might not work perfectly across app launches)
        if let activityData = defaults.data(forKey: activityIdKey) {
            // Activity restoration would need model context, which we don't have here
            // This is a limitation we'll note for the implementation
        }

        if isRunning {
            startUITimer()
            startLiveActivityTimer()
        }

        elapsedTime = getTotalElapsedTime()
    }

    private func clearTimerState() {
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: startTimeKey)
        defaults.removeObject(forKey: pausedTimeKey)
        defaults.removeObject(forKey: activityIdKey)
        defaults.removeObject(forKey: isRunningKey)
    }
}

// TimerActivityAttributes is now in Shared/Models/TimerActivityAttributes.swift