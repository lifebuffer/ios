import Foundation
import SwiftData

enum ActivityStatus: String, Codable, CaseIterable {
    case new = "new"
    case inProgress = "in_progress"
    case done = "done"
}

enum SyncStatus: Int, Codable {
    case synced = 0
    case pending = 1
    case conflict = 2
}

@Model
final class Activity {
    var id: UUID = UUID()
    var serverId: String?
    var title: String
    var notes: String?
    var status: String
    var time: Int32 // minutes
    var date: Date
    var createdAt: Date
    var updatedAt: Date
    var deletedAt: Date?
    var syncStatusRaw: Int

    @Relationship
    var context: Context?

    @Relationship
    var day: Day?

    @Relationship
    var user: User?

    @Transient
    var activityStatus: ActivityStatus {
        get { ActivityStatus(rawValue: status) ?? .new }
        set { status = newValue.rawValue }
    }

    @Transient
    var syncStatus: SyncStatus {
        get { SyncStatus(rawValue: syncStatusRaw) ?? .pending }
        set { syncStatusRaw = newValue.rawValue }
    }

    @Transient
    var timeInMinutes: Int {
        get { Int(time) }
        set { time = Int32(newValue) }
    }

    @Transient
    var formattedTime: String {
        let hours = timeInMinutes / 60
        let minutes = timeInMinutes % 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }

    init(title: String, date: Date = Date()) {
        self.title = title
        self.date = date
        self.status = ActivityStatus.new.rawValue
        self.time = 0
        self.createdAt = Date()
        self.updatedAt = Date()
        self.syncStatusRaw = SyncStatus.pending.rawValue
    }
}