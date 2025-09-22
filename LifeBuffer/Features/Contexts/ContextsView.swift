import SwiftUI
import SwiftData

struct ContextsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) var colorScheme
    @Query(sort: \Context.sortOrder) private var contexts: [Context]
    @Query private var activities: [Activity]
    @State private var showingAddContext = false
    @State private var selectedContext: Context?

    private var activeContexts: [Context] {
        contexts.filter { $0.deletedAt == nil }
    }

    var body: some View {
        NavigationStack {
            List {
                // All Activities
                NavigationLink(destination: ActivitiesListView(context: nil)) {
                    HStack {
                        Image(systemName: "tray.full")
                            .font(.title2)
                            .frame(width: 30)
                            .foregroundColor(.customAccent)
                        Text("All Activities")
                            .font(.headline)
                        Spacer()
                        Text("\(allActivitiesCount)")
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 8)
                }

                // Context List
                Section(header: Text("Contexts")) {
                    ForEach(activeContexts) { context in
                        NavigationLink(destination: ActivitiesListView(context: context)) {
                            HStack {
                                Text(context.icon)
                                    .font(.title2)
                                    .frame(width: 30)

                                Text(context.name)
                                    .font(.headline)

                                Spacer()

                                Text("\(context.activityCount)")
                                    .foregroundColor(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                deleteContext(context)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }

                            Button {
                                selectedContext = context
                            } label: {
                                Label("Edit", systemImage: "pencil")
                            }
                            .tint(.customAccent)
                        }
                    }
                    .onMove(perform: moveContexts)
                }

                // Add Context Button
                Section {
                    Button(action: { showingAddContext = true }) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                                .foregroundColor(.customAccent)
                            Text("Add Context")
                                .foregroundColor(.customAccent)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.adaptiveBackground(colorScheme))
            .listRowBackground(Color.adaptiveQuaternaryBackground(colorScheme))
            .navigationTitle("Contexts")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    EditButton()
                }
            }
            .onAppear {
                print("ContextsView: Appeared - found \(contexts.count) contexts")
            }
            .refreshable {
                // Manual refresh for testing
                let syncEngine = SyncEngine(modelContext: modelContext)
                await syncEngine.performInitialDataFetch()
            }
        }
        .sheet(isPresented: $showingAddContext) {
            ContextEditView(context: nil)
        }
        .sheet(item: $selectedContext) { context in
            ContextEditView(context: context)
        }
    }

    private var allActivitiesCount: Int {
        activities.filter { $0.deletedAt == nil }.count
    }

    private func deleteContext(_ context: Context) {
        withAnimation {
            context.deletedAt = Date()
            context.updatedAt = Date()
            context.syncStatus = .pending
        }
    }

    private func moveContexts(from source: IndexSet, to destination: Int) {
        var orderedContexts = activeContexts
        orderedContexts.move(fromOffsets: source, toOffset: destination)

        for (index, context) in orderedContexts.enumerated() {
            context.sortOrder = Int32(index)
            context.updatedAt = Date()
            context.syncStatus = .pending
        }
    }
}

struct ContextEditView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) var colorScheme
    @State private var name: String = ""
    @State private var icon: String = "📁"
    @State private var selectedColor: Color = .customAccent
    @State private var showingEmojiPicker = false

    let context: Context?

    let availableColors: [Color] = [
        .blue, .green, .orange, .red, .purple,
        .pink, .yellow, .indigo, .teal, .brown,
        .gray, .mint
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Name")) {
                    TextField("Context name", text: $name)
                }

                Section(header: Text("Icon")) {
                    HStack {
                        Text(icon)
                            .font(.largeTitle)
                            .frame(width: 60, height: 60)
                            .background(Color.adaptiveQuaternaryBackground(colorScheme))
                            .cornerRadius(10)

                        Spacer()

                        Button("Choose Emoji") {
                            showingEmojiPicker = true
                        }
                    }
                }

                Section(header: Text("Color")) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 20) {
                        ForEach(availableColors, id: \.self) { color in
                            Circle()
                                .fill(color)
                                .frame(width: 40, height: 40)
                                .overlay(
                                    selectedColor == color ?
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.white)
                                        .font(.body.bold())
                                    : nil
                                )
                                .onTapGesture {
                                    selectedColor = color
                                }
                        }
                    }
                    .padding(.vertical)
                }
            }
            .navigationTitle(context == nil ? "New Context" : "Edit Context")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveContext()
                    }
                    .fontWeight(.semibold)
                    .disabled(name.isEmpty)
                }
            }
        }
        .onAppear {
            loadContext()
        }
        .sheet(isPresented: $showingEmojiPicker) {
            EmojiPickerView(selectedEmoji: $icon)
        }
    }

    private func loadContext() {
        if let context = context {
            name = context.name
            icon = context.icon
            selectedColor = context.color
        }
    }

    private func saveContext() {
        if let context = context {
            context.name = name
            context.icon = icon
            context.colorHex = selectedColor.toHex()
            context.updatedAt = Date()
            context.syncStatus = .pending
        } else {
            let newContext = Context(
                name: name,
                icon: icon,
                colorHex: selectedColor.toHex()
            )
            newContext.syncStatus = .pending
            modelContext.insert(newContext)
        }
        dismiss()
    }
}

struct EmojiPickerView: View {
    @Binding var selectedEmoji: String
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colorScheme

    let emojis = [
        "💼", "🏃", "📚", "🏠", "🎯", "🚀", "💡", "🎨", "🎵", "🎮",
        "📝", "💰", "🏋️", "🍎", "🚗", "✈️", "📱", "💻", "📷", "🎬",
        "⚽", "🏀", "🎾", "🎳", "🎯", "🎪", "🎭", "🎨", "🎯", "🎲",
        "🏖️", "🏔️", "🏕️", "🏡", "🏢", "🏪", "🏫", "🏥", "🏦", "🏭"
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 20) {
                    ForEach(emojis, id: \.self) { emoji in
                        Text(emoji)
                            .font(.largeTitle)
                            .frame(width: 60, height: 60)
                            .background(
                                selectedEmoji == emoji ?
                                Color.customAccent.opacity(0.2) :
                                Color.adaptiveQuaternaryBackground(colorScheme)
                            )
                            .cornerRadius(10)
                            .onTapGesture {
                                selectedEmoji = emoji
                                dismiss()
                            }
                    }
                }
                .padding()
            }
            .navigationTitle("Choose Emoji")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    ContextsView()
        .modelContainer(for: [Context.self, Activity.self], inMemory: true)
}