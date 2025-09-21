import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ExportDataView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var activities: [Activity]
    @Query private var contexts: [Context]
    @Query private var days: [Day]
    @State private var exportFormat: ExportFormat = .json
    @State private var isExporting = false
    @State private var exportURL: URL?
    @State private var showingShareSheet = false

    enum ExportFormat: String, CaseIterable {
        case json = "JSON"
        case csv = "CSV"
        case markdown = "Markdown"

        var fileExtension: String {
            switch self {
            case .json: return "json"
            case .csv: return "csv"
            case .markdown: return "md"
            }
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Export Format")) {
                    Picker("Format", selection: $exportFormat) {
                        ForEach(ExportFormat.allCases, id: \.self) { format in
                            Text(format.rawValue).tag(format)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section(header: Text("Data to Export")) {
                    DataRow(title: "Activities", count: activities.filter { $0.deletedAt == nil }.count)
                    DataRow(title: "Contexts", count: contexts.filter { $0.deletedAt == nil }.count)
                    DataRow(title: "Day Notes", count: days.filter { $0.notes != nil }.count)
                }

                Section {
                    Button(action: exportData) {
                        HStack {
                            Image(systemName: "square.and.arrow.up")
                                .foregroundColor(.blue)
                            Text("Export Data")
                                .foregroundColor(.blue)
                            Spacer()
                            if isExporting {
                                ProgressView()
                                    .scaleEffect(0.8)
                            }
                        }
                    }
                    .disabled(isExporting)
                }

                Section(footer: Text("Your data will be exported in \(exportFormat.rawValue) format. You can share it or save it to Files.")) {
                    EmptyView()
                }
            }
            .navigationTitle("Export Data")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
        .sheet(isPresented: $showingShareSheet) {
            if let url = exportURL {
                ShareSheet(items: [url])
            }
        }
    }

    func exportData() {
        isExporting = true

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            let fileName = "LifeBuffer_Export_\(Date().timeIntervalSince1970).\(exportFormat.fileExtension)"
            let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)

            do {
                let content = generateExportContent()
                try content.write(to: tempURL, atomically: true, encoding: .utf8)
                exportURL = tempURL
                isExporting = false
                showingShareSheet = true
            } catch {
                print("Export failed: \(error)")
                isExporting = false
            }
        }
    }

    func generateExportContent() -> String {
        switch exportFormat {
        case .json:
            return generateJSON()
        case .csv:
            return generateCSV()
        case .markdown:
            return generateMarkdown()
        }
    }

    func generateJSON() -> String {
        let activeActivities = activities.filter { $0.deletedAt == nil }
        let activeContexts = contexts.filter { $0.deletedAt == nil }

        let exportData: [String: Any] = [
            "exportDate": ISO8601DateFormatter().string(from: Date()),
            "activities": activeActivities.map { activity in
                [
                    "title": activity.title,
                    "status": activity.status,
                    "time": activity.timeInMinutes,
                    "date": ISO8601DateFormatter().string(from: activity.date),
                    "notes": activity.notes ?? "",
                    "context": activity.context?.name ?? ""
                ]
            },
            "contexts": activeContexts.map { context in
                [
                    "name": context.name,
                    "icon": context.icon,
                    "color": context.colorHex
                ]
            }
        ]

        if let jsonData = try? JSONSerialization.data(withJSONObject: exportData, options: .prettyPrinted),
           let jsonString = String(data: jsonData, encoding: .utf8) {
            return jsonString
        }
        return "{}"
    }

    func generateCSV() -> String {
        var csv = "Date,Title,Status,Time (minutes),Context,Notes\n"
        let activeActivities = activities.filter { $0.deletedAt == nil }

        for activity in activeActivities {
            let dateStr = DateFormatter.localizedString(from: activity.date, dateStyle: .short, timeStyle: .none)
            let title = activity.title.replacingOccurrences(of: ",", with: ";")
            let notes = (activity.notes ?? "").replacingOccurrences(of: ",", with: ";")
            let context = activity.context?.name ?? ""

            csv += "\(dateStr),\(title),\(activity.status),\(activity.timeInMinutes),\(context),\(notes)\n"
        }
        return csv
    }

    func generateMarkdown() -> String {
        var markdown = "# LifeBuffer Export\n\n"
        markdown += "**Export Date:** \(DateFormatter.localizedString(from: Date(), dateStyle: .long, timeStyle: .short))\n\n"

        markdown += "## Activities\n\n"
        let groupedActivities = Dictionary(grouping: activities.filter { $0.deletedAt == nil }) { activity in
            DateFormatter.localizedString(from: activity.date, dateStyle: .long, timeStyle: .none)
        }

        for (date, activities) in groupedActivities.sorted(by: { $0.key > $1.key }) {
            markdown += "### \(date)\n\n"
            for activity in activities {
                let status = activity.activityStatus == .done ? "✅" : activity.activityStatus == .inProgress ? "🔄" : "⭕"
                markdown += "- \(status) **\(activity.title)** (\(activity.formattedTime))\n"
                if let context = activity.context {
                    markdown += "  - Context: \(context.icon) \(context.name)\n"
                }
                if let notes = activity.notes {
                    markdown += "  - Notes: \(notes)\n"
                }
            }
            markdown += "\n"
        }

        return markdown
    }
}

struct DataRow: View {
    let title: String
    let count: Int

    var body: some View {
        HStack {
            Text(title)
                .font(.body)
            Spacer()
            Text("\(count) items")
                .font(.callout)
                .foregroundColor(.secondary)
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: SwiftUI.UIViewControllerRepresentableContext<ShareSheet>) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: SwiftUI.UIViewControllerRepresentableContext<ShareSheet>) {
        // No updates needed
    }
}

#Preview {
    ExportDataView()
        .modelContainer(for: [Activity.self, Context.self, Day.self], inMemory: true)
}