import SwiftUI
import UserNotifications

struct NotificationSettingsView: View {
    @State private var dailyReminder = UserDefaults.standard.bool(forKey: "dailyReminder")
    @State private var weeklyReport = UserDefaults.standard.bool(forKey: "weeklyReport")
    @State private var streakNotifications = UserDefaults.standard.bool(forKey: "streakNotifications")
    @State private var reminderTime = UserDefaults.standard.object(forKey: "reminderTime") as? Date ?? Calendar.current.date(bySettingHour: 20, minute: 0, second: 0, of: Date())!
    @State private var hasNotificationPermission = false

    var body: some View {
        Form {
            Section(header: Text("Notifications")) {
                Toggle(isOn: $dailyReminder) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Daily Reminder")
                            .font(.body)
                        Text("Remind me to log my activities")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .onChange(of: dailyReminder) { newValue in
                    UserDefaults.standard.set(newValue, forKey: "dailyReminder")
                    if newValue {
                        scheduleDailyNotification()
                    } else {
                        cancelDailyNotification()
                    }
                }

                if dailyReminder {
                    DatePicker(
                        "Reminder Time",
                        selection: $reminderTime,
                        displayedComponents: [.hourAndMinute]
                    )
                    .onChange(of: reminderTime) { newValue in
                        UserDefaults.standard.set(newValue, forKey: "reminderTime")
                        scheduleDailyNotification()
                    }
                }
            }

            Section {
                Toggle(isOn: $weeklyReport) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Weekly Summary")
                            .font(.body)
                        Text("Get a summary of your week")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .onChange(of: weeklyReport) { newValue in
                    UserDefaults.standard.set(newValue, forKey: "weeklyReport")
                }

                Toggle(isOn: $streakNotifications) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Streak Tracking")
                            .font(.body)
                        Text("Celebrate your consistency")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .onChange(of: streakNotifications) { newValue in
                    UserDefaults.standard.set(newValue, forKey: "streakNotifications")
                }
            }

            if !hasNotificationPermission {
                Section {
                    Button(action: requestNotificationPermission) {
                        HStack {
                            Image(systemName: "bell.badge")
                                .foregroundColor(.blue)
                            Text("Enable Notifications")
                                .foregroundColor(.blue)
                        }
                    }
                }
            }
        }
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            checkNotificationPermission()
        }
    }

    func checkNotificationPermission() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                hasNotificationPermission = settings.authorizationStatus == .authorized
            }
        }
    }

    func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
            DispatchQueue.main.async {
                hasNotificationPermission = granted
            }
        }
    }

    func scheduleDailyNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Time to Log!"
        content.body = "Don't forget to log your activities for today"
        content.sound = .default

        let dateComponents = Calendar.current.dateComponents([.hour, .minute], from: reminderTime)
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)

        let request = UNNotificationRequest(
            identifier: "dailyReminder",
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request)
    }

    func cancelDailyNotification() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["dailyReminder"])
    }
}

#Preview {
    NavigationStack {
        NotificationSettingsView()
    }
}