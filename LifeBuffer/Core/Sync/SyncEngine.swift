import Foundation
import SwiftData
import Combine
import Network

protocol SyncableEntity {
    var syncStatus: SyncStatus { get set }
    var updatedAt: Date { get set }
    var serverId: String? { get set }
}

class SyncEngine: ObservableObject {
    @Published var isSyncing = false
    @Published var lastSyncDate: Date?
    @Published var syncErrors: [String] = []

    private let modelContext: ModelContext
    private let apiClient = APIClient.shared
    private var syncTimer: Timer?

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        setupAutoSync()
    }

    private func setupAutoSync() {
        // Sync every 5 minutes when app is active
        syncTimer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { _ in
            Task {
                await self.performFullSync()
            }
        }

        // Sync on network reconnection
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(networkStatusChanged),
            name: .init("NetworkStatusChanged"),
            object: nil
        )
    }

    @objc private func networkStatusChanged() {
        Task {
            await performFullSync()
        }
    }

    func performFullSync() async {
        guard !isSyncing else { return }

        await MainActor.run {
            isSyncing = true
            syncErrors.removeAll()
        }

        do {
            // Sync contexts first (as activities depend on them)
            try await syncContexts()

            // Sync activities
            try await syncActivities()

            // Sync day notes
            try await syncDays()

            await MainActor.run {
                lastSyncDate = Date()
                UserDefaults.standard.set(lastSyncDate, forKey: "lastSyncTime")
            }
        } catch {
            await MainActor.run {
                syncErrors.append(error.localizedDescription)
            }
        }

        await MainActor.run {
            isSyncing = false
        }
    }

    private func syncContexts() async throws {
        let descriptor = FetchDescriptor<Context>(
            predicate: #Predicate { $0.syncStatusRaw == 1 } // SyncStatus.pending
        )
        let pendingContexts = try modelContext.fetch(descriptor)

        for context in pendingContexts {
            do {
                if context.serverId == nil {
                    // Create new context on server
                    let response = try await createContextOnServer(context)
                    context.serverId = Int32(response.id)
                } else {
                    // Update existing context
                    try await updateContextOnServer(context)
                }
                context.syncStatus = .synced
            } catch {
                context.syncStatus = .conflict
                throw error
            }
        }

        try modelContext.save()
    }

    private func syncActivities() async throws {
        let descriptor = FetchDescriptor<Activity>(
            predicate: #Predicate { $0.syncStatusRaw == 1 } // SyncStatus.pending
        )
        let pendingActivities = try modelContext.fetch(descriptor)

        for activity in pendingActivities {
            do {
                if let deletedAt = activity.deletedAt {
                    // Delete from server if exists
                    if let serverId = activity.serverId {
                        try await apiClient.deleteActivity(id: serverId)
                    }
                    // Remove from local database
                    modelContext.delete(activity)
                } else if activity.serverId == nil {
                    // Create new activity on server
                    let response = try await apiClient.createActivity(activity)
                    activity.serverId = response.id
                    activity.syncStatus = .synced
                } else {
                    // Update existing activity
                    let response = try await apiClient.updateActivity(
                        id: activity.serverId!,
                        activity
                    )
                    activity.syncStatus = .synced
                }
            } catch {
                activity.syncStatus = .conflict
                throw error
            }
        }

        try modelContext.save()
    }

    func syncSingleActivity(_ activity: Activity) async throws {
        do {
            if activity.deletedAt != nil {
                // Delete from server if exists
                if let serverId = activity.serverId {
                    try await apiClient.deleteActivity(id: serverId)
                    print("SyncEngine: Successfully deleted activity \(serverId) from server")
                }
                // Remove from local database
                modelContext.delete(activity)
            } else if activity.serverId == nil {
                // Create new activity on server
                let response = try await apiClient.createActivity(activity)
                activity.serverId = response.id
                activity.syncStatus = .synced
                print("SyncEngine: Successfully created activity \(response.id) on server")
            } else {
                // Update existing activity
                let _ = try await apiClient.updateActivity(
                    id: activity.serverId!,
                    activity
                )
                activity.syncStatus = .synced
                print("SyncEngine: Successfully updated activity \(activity.serverId!) on server")
            }

            try modelContext.save()
        } catch {
            activity.syncStatus = .conflict
            print("SyncEngine: Failed to sync activity: \(error)")
            throw error
        }
    }

    func fetchActivitiesForDate(_ date: Date) async {
        print("SyncEngine: Fetching activities for date: \(date)")
        do {
            let todayResponse = try await apiClient.fetchToday(date: date)
            print("SyncEngine: Successfully fetched \(todayResponse.activities.count) activities for date")

            // Remove existing activities for this date that are not on server
            let calendar = Calendar.current
            let startOfDay = calendar.startOfDay(for: date)
            let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!

            let existingActivitiesDescriptor = FetchDescriptor<Activity>(
                predicate: #Predicate<Activity> { activity in
                    activity.date >= startOfDay && activity.date < endOfDay
                }
            )
            let existingActivities = try modelContext.fetch(existingActivitiesDescriptor)
            let serverActivityIds = Set(todayResponse.activities.map { $0.id })

            // Mark activities not on server as deleted
            for activity in existingActivities {
                if let serverId = activity.serverId, !serverActivityIds.contains(serverId) {
                    print("SyncEngine: Marking activity '\(activity.title)' as deleted (not found on server)")
                    activity.deletedAt = Date()
                    activity.syncStatus = .synced
                }
            }

            // Store/update activities from server
            for activityDTO in todayResponse.activities {
                let activityServerId = activityDTO.id
                let descriptor = FetchDescriptor<Activity>(
                    predicate: #Predicate<Activity> { activity in
                        activity.serverId == activityServerId
                    }
                )
                let existingActivities = try modelContext.fetch(descriptor)

                if let existingActivity = existingActivities.first {
                    // Update existing activity
                    existingActivity.title = activityDTO.title
                    existingActivity.notes = activityDTO.notes
                    existingActivity.status = activityDTO.status
                    existingActivity.time = Int32(activityDTO.time ?? 0)
                    existingActivity.syncStatus = .synced
                    existingActivity.deletedAt = nil // Restore if it was deleted locally

                    // Update context
                    if let contextIdString = activityDTO.contextId,
                       let contextId = Int(contextIdString) {
                        let contextServerId = Int32(contextId)
                        let contextDescriptor = FetchDescriptor<Context>(
                            predicate: #Predicate<Context> { context in
                                context.serverId == contextServerId
                            }
                        )
                        if let context = try modelContext.fetch(contextDescriptor).first {
                            existingActivity.context = context
                        }
                    } else {
                        existingActivity.context = nil
                    }

                    print("SyncEngine: Updated existing activity: \(activityDTO.title)")
                } else {
                    // Create new activity
                    let activity = Activity(title: activityDTO.title, date: date)
                    activity.notes = activityDTO.notes
                    activity.status = activityDTO.status
                    activity.time = Int32(activityDTO.time ?? 0)
                    activity.serverId = activityDTO.id
                    activity.syncStatus = .synced

                    // Find and set context
                    if let contextIdString = activityDTO.contextId,
                       let contextId = Int(contextIdString) {
                        let contextServerId = Int32(contextId)
                        let contextDescriptor = FetchDescriptor<Context>(
                            predicate: #Predicate<Context> { context in
                                context.serverId == contextServerId
                            }
                        )
                        if let context = try modelContext.fetch(contextDescriptor).first {
                            activity.context = context
                        }
                    }

                    modelContext.insert(activity)
                    print("SyncEngine: Created new activity: \(activityDTO.title)")
                }
            }

            try modelContext.save()
            print("SyncEngine: Successfully refreshed activities for date")
        } catch {
            print("SyncEngine: Failed to fetch activities for date: \(error)")
        }
    }

    private func syncDays() async throws {
        let descriptor = FetchDescriptor<Day>(
            predicate: #Predicate { $0.syncStatusRaw == 1 } // SyncStatus.pending
        )
        let pendingDays = try modelContext.fetch(descriptor)

        for day in pendingDays {
            do {
                // Update day notes on server
                try await updateDayOnServer(day)
                day.syncStatus = .synced
            } catch {
                day.syncStatus = .conflict
                throw error
            }
        }

        try modelContext.save()
    }

    private func createContextOnServer(_ context: Context) async throws -> ContextDTO {
        // In a real implementation, this would call the API
        // For now, return a mock response
        return ContextDTO(
            id: Int.random(in: 1...1000),
            name: context.name,
            icon: context.icon,
            color: context.colorHex,
            sortOrder: Int(context.sortOrder),
            createdAt: ISO8601DateFormatter().string(from: context.createdAt),
            updatedAt: ISO8601DateFormatter().string(from: context.updatedAt)
        )
    }

    private func updateContextOnServer(_ context: Context) async throws {
        // In a real implementation, this would call the API
        // For now, just simulate success
    }

    private func updateDayOnServer(_ day: Day) async throws {
        // In a real implementation, this would call the API
        // For now, just simulate success
    }

    func resolveConflict<T: SyncableEntity>(_ local: T, _ remote: T) -> T {
        // Simple last-write-wins strategy
        if local.updatedAt > remote.updatedAt {
            return local
        } else {
            return remote
        }
    }

    func queueForSync<T: SyncableEntity>(_ entity: T) {
        var mutableEntity = entity
        mutableEntity.syncStatus = .pending
        mutableEntity.updatedAt = Date()

        // Trigger sync after a delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            Task {
                await self.performFullSync()
            }
        }
    }

    func performInitialDataFetch() async {
        guard !isSyncing else { return }

        print("SyncEngine: Starting initial data fetch...")

        await MainActor.run {
            isSyncing = true
            syncErrors.removeAll()
        }

        do {
            // Fetch contexts from server
            try await fetchAndStoreContexts()

            // Fetch today's data from server
            try await fetchAndStoreTodayData()

            await MainActor.run {
                lastSyncDate = Date()
                UserDefaults.standard.set(lastSyncDate, forKey: "lastSyncTime")
            }

            print("SyncEngine: Initial data fetch completed successfully")
        } catch {
            print("SyncEngine: Initial data fetch failed: \(error)")
            await MainActor.run {
                syncErrors.append("Initial data fetch failed: \(error.localizedDescription)")
            }
        }

        await MainActor.run {
            isSyncing = false
        }
    }

    private func fetchAndStoreContexts() async throws {
        print("SyncEngine: Fetching contexts from server...")

        let contextDTOs = try await apiClient.fetchContexts()
        print("SyncEngine: Successfully fetched \(contextDTOs.count) contexts from server")

        for contextDTO in contextDTOs {
            // Check if context already exists
            let contextServerId = Int32(contextDTO.id)
            let descriptor = FetchDescriptor<Context>(
                predicate: #Predicate<Context> { context in
                    context.serverId == contextServerId
                }
            )

            let existingContexts = try modelContext.fetch(descriptor)

            if existingContexts.isEmpty {
                // Create new context with default values if not provided
                let defaultColor = "#007AFF" // Default blue color
                let defaultIcon = "📁" // Default folder icon
                let context = Context(
                    name: contextDTO.name,
                    icon: contextDTO.icon ?? defaultIcon,
                    colorHex: contextDTO.color ?? defaultColor
                )
                context.serverId = Int32(contextDTO.id)
                context.sortOrder = Int32(contextDTO.sortOrder ?? 0)
                context.syncStatus = .synced

                modelContext.insert(context)
                print("SyncEngine: Created new context: \(contextDTO.name) with icon: \(contextDTO.icon ?? defaultIcon), color: \(contextDTO.color ?? defaultColor)")
            } else {
                print("SyncEngine: Context \(contextDTO.name) already exists, skipping")
            }
        }

        try modelContext.save()
        print("SyncEngine: Saved \(contextDTOs.count) contexts to local storage")
    }

    private func fetchAndStoreTodayData() async throws {
        print("SyncEngine: Fetching today's data from server...")
        let today = Date()
        let todayResponse = try await apiClient.fetchToday(date: today)
        print("SyncEngine: Successfully fetched today's data - \(todayResponse.activities.count) activities, \(todayResponse.contexts.count) contexts")

        // Store activities
        for activityDTO in todayResponse.activities {
            // Check if activity already exists
            let activityServerId = activityDTO.id
            let descriptor = FetchDescriptor<Activity>(
                predicate: #Predicate<Activity> { activity in
                    activity.serverId == activityServerId
                }
            )

            let existingActivities = try modelContext.fetch(descriptor)

            if existingActivities.isEmpty {
                // Create new activity with default time if not provided
                let defaultTime = 0 // Default 0 minutes
                let activity = Activity(title: activityDTO.title, date: today)
                activity.notes = activityDTO.notes
                activity.status = activityDTO.status
                activity.time = Int32(activityDTO.time ?? defaultTime)
                activity.serverId = activityDTO.id
                activity.syncStatus = .synced

                // Find and set context if exists
                if let contextIdString = activityDTO.contextId,
                   let contextId = Int(contextIdString) {
                    let contextId32 = Int32(contextId)
                    let contextDescriptor = FetchDescriptor<Context>(
                        predicate: #Predicate<Context> { context in
                            context.serverId == contextId32
                        }
                    )
                    let contexts = try modelContext.fetch(contextDescriptor)
                    if let context = contexts.first {
                        activity.context = context
                        print("SyncEngine: Assigned activity \(activityDTO.title) to context \(context.name)")
                    } else {
                        print("SyncEngine: Could not find context with serverId \(contextId32) for activity \(activityDTO.title)")
                    }
                }

                modelContext.insert(activity)
                print("SyncEngine: Created new activity: \(activityDTO.title) with time: \(activityDTO.time ?? defaultTime) minutes")
            } else {
                print("SyncEngine: Activity \(activityDTO.title) already exists, skipping")
            }
        }

        try modelContext.save()
        print("SyncEngine: Saved \(todayResponse.activities.count) activities to local storage")
    }

    deinit {
        syncTimer?.invalidate()
    }
}

// Network Reachability Helper

class NetworkMonitor: ObservableObject {
    static let shared = NetworkMonitor()
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "NetworkMonitor")
    @Published var isConnected = true

    init() {
        monitor.pathUpdateHandler = { path in
            DispatchQueue.main.async {
                self.isConnected = path.status == .satisfied
                NotificationCenter.default.post(
                    name: .init("NetworkStatusChanged"),
                    object: nil
                )
            }
        }
        monitor.start(queue: queue)
    }
}