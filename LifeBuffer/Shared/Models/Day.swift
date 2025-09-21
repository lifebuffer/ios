import Foundation
import SwiftData

@Model
final class Day {
    var id: UUID = UUID()
    var date: Date
    var notes: String? // Markdown
    var mood: Int16? // 1-5 scale
    var createdAt: Date
    var updatedAt: Date
    var syncStatusRaw: Int

    @Relationship(deleteRule: .cascade, inverse: \Activity.day)
    var activities: [Activity]?

    @Relationship
    var user: User?

    @Transient
    var syncStatus: SyncStatus {
        get { SyncStatus(rawValue: syncStatusRaw) ?? .pending }
        set { syncStatusRaw = newValue.rawValue }
    }

    @Transient
    var completedActivities: [Activity] {
        activities?.filter { $0.activityStatus == .done && $0.deletedAt == nil } ?? []
    }

    @Transient
    var inProgressActivities: [Activity] {
        activities?.filter { $0.activityStatus == .inProgress && $0.deletedAt == nil } ?? []
    }

    @Transient
    var newActivities: [Activity] {
        activities?.filter { $0.activityStatus == .new && $0.deletedAt == nil } ?? []
    }

    @Transient
    var totalMinutes: Int {
        activities?.filter { $0.deletedAt == nil }
            .reduce(0) { $0 + $1.timeInMinutes } ?? 0
    }

    @Transient
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }

    init(date: Date) {
        self.date = Calendar.current.startOfDay(for: date)
        self.createdAt = Date()
        self.updatedAt = Date()
        self.syncStatusRaw = SyncStatus.pending.rawValue
    }
}