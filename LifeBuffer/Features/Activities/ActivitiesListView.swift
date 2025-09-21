import SwiftUI
import SwiftData

struct ActivitiesListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var activities: [Activity]
    @State private var searchText = ""
    @State private var selectedDate: Date?
    @State private var showingDatePicker = false

    let context: Context?

    private var filteredActivities: [Activity] {
        var result = activities.filter { $0.deletedAt == nil }

        // Filter by context
        if let context = context {
            result = result.filter { $0.context?.id == context.id }
        }

        // Filter by search text
        if !searchText.isEmpty {
            result = result.filter {
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                ($0.notes?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }

        // Filter by date
        if let selectedDate = selectedDate {
            let calendar = Calendar.current
            result = result.filter {
                calendar.isDate($0.date, inSameDayAs: selectedDate)
            }
        }

        return result.sorted { $0.createdAt > $1.createdAt }
    }

    private var groupedActivities: [(String, [Activity])] {
        let grouped = Dictionary(grouping: filteredActivities) { activity in
            formatDate(activity.date)
        }
        return grouped.sorted { $0.key > $1.key }
    }

    var body: some View {
        VStack {
            // Search and Filter Bar
            HStack {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    TextField("Search activities...", text: $searchText)
                }
                .padding(8)
                .background(Color(.secondarySystemBackground))
                .cornerRadius(10)

                Button(action: { showingDatePicker = true }) {
                    Image(systemName: selectedDate == nil ? "calendar" : "calendar.badge.checkmark")
                        .foregroundColor(selectedDate == nil ? .blue : .green)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)

            // Activities List
            if filteredActivities.isEmpty {
                EmptyActivitiesView()
            } else {
                List {
                    ForEach(groupedActivities, id: \.0) { date, activities in
                        Section(header: Text(date)) {
                            ForEach(activities) { activity in
                                ActivityRowView(activity: activity)
                                    .listRowInsets(EdgeInsets())
                                    .listRowBackground(Color.clear)
                            }
                        }
                    }
                }
                .listStyle(PlainListStyle())
            }
        }
        .navigationTitle(context?.name ?? "All Activities")
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $showingDatePicker) {
            DatePickerSheet(selectedDate: $selectedDate)
        }
    }

    private func formatDate(_ date: Date) -> String {
        let calendar = Calendar.current
        let formatter = DateFormatter()

        if calendar.isDateInToday(date) {
            return "Today"
        } else if calendar.isDateInYesterday(date) {
            return "Yesterday"
        } else if calendar.isDate(date, equalTo: Date(), toGranularity: .weekOfYear) {
            formatter.dateFormat = "EEEE"
            return formatter.string(from: date)
        } else {
            formatter.dateStyle = .medium
            formatter.timeStyle = .none
            return formatter.string(from: date)
        }
    }
}

struct EmptyActivitiesView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "tray")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            Text("No activities found")
                .font(.title2)
                .foregroundColor(.secondary)
            Text("Try adjusting your filters or search")
                .font(.body)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct DatePickerSheet: View {
    @Binding var selectedDate: Date?
    @Environment(\.dismiss) var dismiss

    @State private var tempDate = Date()

    var body: some View {
        NavigationStack {
            VStack {
                DatePicker(
                    "Select Date",
                    selection: $tempDate,
                    displayedComponents: [.date]
                )
                .datePickerStyle(.graphical)
                .padding()

                Spacer()
            }
            .navigationTitle("Filter by Date")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Clear") {
                        selectedDate = nil
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Apply") {
                        selectedDate = tempDate
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .onAppear {
            if let date = selectedDate {
                tempDate = date
            }
        }
    }
}

#Preview {
    NavigationStack {
        ActivitiesListView(context: nil)
            .modelContainer(for: [Activity.self, Context.self], inMemory: true)
    }
}