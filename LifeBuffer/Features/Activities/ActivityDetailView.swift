import SwiftUI
import SwiftData

struct ActivityDetailView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) var colorScheme
    @Query private var contexts: [Context]

    @State private var title: String = ""
    @State private var notes: String = ""
    @State private var selectedStatus: ActivityStatus = .new
    @State private var selectedContext: Context?
    @State private var timeHours: Int = 0
    @State private var timeMinutes: Int = 0
    @State private var showingTimer = false
    @State private var showingDeleteAlert = false
    @State private var isSyncing = false

    let activity: Activity?
    let date: Date

    init(activity: Activity?, date: Date) {
        self.activity = activity
        self.date = date
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Title")) {
                    TextField("Activity title", text: $title)
                        .font(.body)
                }

                Section(header: Text("Status")) {
                    Picker("Status", selection: $selectedStatus) {
                        ForEach(ActivityStatus.allCases, id: \.self) { status in
                            Label {
                                Text(statusLabel(for: status))
                            } icon: {
                                statusIcon(for: status)
                            }
                            .tag(status)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section(header: Text("Context")) {
                    Picker("Context", selection: $selectedContext) {
                        Text("None").tag(nil as Context?)
                        ForEach(contexts.filter { $0.deletedAt == nil }
                            .sorted { $0.sortOrder < $1.sortOrder }) { context in
                            HStack {
                                Text(context.icon)
                                Text(context.name)
                            }
                            .tag(context as Context?)
                        }
                    }
                    .pickerStyle(.menu)
                }

                Section(header: Text("Time Spent")) {
                    HStack {
                        Picker("Hours", selection: $timeHours) {
                            ForEach(0..<24) { hour in
                                Text("\(hour)h").tag(hour)
                            }
                        }
                        .pickerStyle(.wheel)
                        .frame(maxWidth: .infinity)

                        Picker("Minutes", selection: $timeMinutes) {
                            ForEach(0..<60) { minute in
                                Text("\(minute)m").tag(minute)
                            }
                        }
                        .pickerStyle(.wheel)
                        .frame(maxWidth: .infinity)

                        Button(action: { showingTimer = true }) {
                            Image(systemName: "play.fill")
                                .foregroundColor(.blue)
                        }
                        .buttonStyle(.bordered)
                    }
                    .frame(height: 100)
                }

                Section(header: Text("Notes")) {
                    ZStack {
                        Color.adaptiveQuaternaryBackground(colorScheme)
                            .cornerRadius(8)
                        TextEditor(text: $notes)
                            .frame(minHeight: 100)
                            .background(Color.clear)
                    }
                }

                if activity != nil {
                    Section {
                        Button(role: .destructive) {
                            showingDeleteAlert = true
                        } label: {
                            HStack {
                                Spacer()
                                Text("Delete Activity")
                                Spacer()
                            }
                        }
                    }
                }
            }
            .navigationTitle(activity == nil ? "New Activity" : "Edit Activity")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        Task {
                            await saveActivity()
                        }
                    }
                    .fontWeight(.semibold)
                    .disabled(title.isEmpty || isSyncing)
                }
            }
        }
        .onAppear {
            loadActivity()
        }
        .alert("Delete Activity", isPresented: $showingDeleteAlert) {
            Button("Delete", role: .destructive) {
                Task {
                    await deleteActivity()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure you want to delete this activity?")
        }
        .sheet(isPresented: $showingTimer) {
            TimerView()
        }
    }

    private func loadActivity() {
        if let activity = activity {
            title = activity.title
            notes = activity.notes ?? ""
            selectedStatus = activity.activityStatus
            selectedContext = activity.context
            timeHours = activity.timeInMinutes / 60
            timeMinutes = activity.timeInMinutes % 60
        }
    }

    private func saveActivity() async {
        isSyncing = true
        defer { isSyncing = false }

        var activityToSync: Activity?

        if let activity = activity {
            // Update existing
            activity.title = title
            activity.notes = notes.isEmpty ? nil : notes
            activity.activityStatus = selectedStatus
            activity.context = selectedContext
            activity.timeInMinutes = (timeHours * 60) + timeMinutes
            activity.updatedAt = Date()
            activity.syncStatus = .pending
            activityToSync = activity
        } else {
            // Create new
            let newActivity = Activity(title: title, date: date)
            newActivity.notes = notes.isEmpty ? nil : notes
            newActivity.activityStatus = selectedStatus
            newActivity.context = selectedContext
            newActivity.timeInMinutes = (timeHours * 60) + timeMinutes
            newActivity.syncStatus = .pending

            modelContext.insert(newActivity)

            // Create or update Day
            createOrUpdateDay(for: date)
            activityToSync = newActivity
        }

        // Save to local database first
        try? modelContext.save()

        // Immediately sync to server if connected
        if let activityToSync = activityToSync {
            let syncEngine = SyncEngine(modelContext: modelContext)
            do {
                try await syncEngine.syncSingleActivity(activityToSync)
                print("ActivityDetailView: Successfully synced activity to server")
            } catch {
                print("ActivityDetailView: Failed to sync activity: \(error)")
                // Activity remains marked as pending and will sync later
            }
        }

        dismiss()
    }

    private func createOrUpdateDay(for date: Date) {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: date)

        let descriptor = FetchDescriptor<Day>(
            predicate: #Predicate { day in
                day.date == startOfDay
            }
        )

        if (try? modelContext.fetch(descriptor))?.isEmpty ?? true {
            let newDay = Day(date: startOfDay)
            modelContext.insert(newDay)
        }
    }

    private func deleteActivity() async {
        guard let activity = activity else { return }

        isSyncing = true
        defer { isSyncing = false }

        // Mark as deleted locally
        activity.deletedAt = Date()
        activity.updatedAt = Date()
        activity.syncStatus = .pending

        // Save to local database first
        try? modelContext.save()

        // Immediately sync deletion to server if connected
        let syncEngine = SyncEngine(modelContext: modelContext)
        do {
            try await syncEngine.syncSingleActivity(activity)
            print("ActivityDetailView: Successfully synced activity deletion to server")
        } catch {
            print("ActivityDetailView: Failed to sync activity deletion: \(error)")
            // Activity remains marked as pending and will sync later
        }

        dismiss()
    }

    private func statusLabel(for status: ActivityStatus) -> String {
        switch status {
        case .new:
            return "New"
        case .inProgress:
            return "In Progress"
        case .done:
            return "Done"
        }
    }

    private func statusIcon(for status: ActivityStatus) -> some View {
        Group {
            switch status {
            case .new:
                Image(systemName: "circle")
                    .foregroundColor(.gray)
            case .inProgress:
                Image(systemName: "arrow.right.circle")
                    .foregroundColor(.orange)
            case .done:
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
            }
        }
    }
}

#Preview {
    ActivityDetailView(activity: nil, date: Date())
        .modelContainer(for: [Activity.self, Context.self], inMemory: true)
}