import SwiftUI
import SwiftData
import AVFoundation

struct VoiceRecordingView: View {
    @StateObject private var recorder = VoiceRecorder()
    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) var colorScheme
    @State private var showingProcessingSheet = false
    @State private var processedTitle = ""
    @State private var processedNotes = ""
    @State private var isProcessing = false
    @State private var processingError: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 40) {
                Spacer()

                // Recording Status
                Text(isProcessing ? "Processing..." : (recorder.isRecording ? "Recording..." : "Tap to Start"))
                    .font(.title2)
                    .foregroundColor(isProcessing ? .orange : (recorder.isRecording ? .red : .secondary))

                // Microphone Icon with Animation
                ZStack {
                    if recorder.isRecording {
                        Circle()
                            .fill(Color.red.opacity(0.2))
                            .frame(width: 150, height: 150)
                            .scaleEffect(recorder.isRecording ? 1.2 : 1.0)
                            .animation(.easeInOut(duration: 0.5).repeatForever(), value: recorder.isRecording)
                    }

                    Image(systemName: "mic.fill")
                        .font(.system(size: 80))
                        .foregroundColor(recorder.isRecording ? .red : .blue)
                        .scaleEffect(recorder.isRecording ? 1.1 : 1.0)
                        .animation(.easeInOut(duration: 0.3), value: recorder.isRecording)
                }
                .onTapGesture {
                    if !isProcessing {
                        if recorder.isRecording {
                            recorder.stopRecording()
                            Task {
                                await processRecording()
                            }
                        } else {
                            recorder.startRecording()
                        }
                    }
                }

                // Audio Waveform Visualization
                if recorder.isRecording {
                    AudioWaveformView(audioLevel: recorder.audioLevel)
                        .frame(height: 60)
                        .padding(.horizontal, 40)
                }

                // Duration
                Text(formatDuration(recorder.recordingDuration))
                    .font(.title)
                    .monospacedDigit()
                    .foregroundColor(.primary)

                Text("Maximum 60 seconds")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                // Action Button
                Button(action: {
                    if recorder.isRecording {
                        recorder.stopRecording()
                        Task {
                            await processRecording()
                        }
                    } else if !isProcessing {
                        dismiss()
                    }
                }) {
                    HStack {
                        if isProcessing {
                            ProgressView()
                                .scaleEffect(0.8)
                                .foregroundColor(.white)
                        }
                        Text(isProcessing ? "Processing..." : (recorder.isRecording ? "Stop & Process" : "Cancel"))
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(isProcessing ? Color.orange : (recorder.isRecording ? Color.red : Color.gray))
                    .foregroundColor(.white)
                    .cornerRadius(10)
                }
                .disabled(isProcessing)
                .padding(.horizontal, 40)
                .padding(.bottom)
            }
            .navigationTitle("Voice Recording")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !recorder.isRecording {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Cancel") {
                            dismiss()
                        }
                    }
                }
            }
        }
        .onAppear {
            recorder.requestPermission()
        }
        .sheet(isPresented: $showingProcessingSheet) {
            ProcessingResultView(
                title: $processedTitle,
                notes: $processedNotes,
                onSave: saveActivity
            )
        }
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    private func processRecording() async {
        guard let audioData = recorder.audioData else { return }

        // Save to VoiceRecording model
        let recording = VoiceRecording(
            audioData: audioData,
            duration: recorder.recordingDuration
        )
        modelContext.insert(recording)

        // Set processing state
        isProcessing = true
        processingError = nil
        recording.processingStatus = .processing

        do {
            // Call the actual API to process the voice recording
            let response = try await APIClient.shared.processVoice(audioData: audioData)

            // Update with API response
            processedTitle = response.title
            processedNotes = response.notes ?? ""
            recording.processedTitle = processedTitle
            recording.processedNotes = processedNotes
            recording.processingStatus = .completed

            isProcessing = false
            showingProcessingSheet = true

            print("Voice processing successful: title='\(response.title)', notes='\(response.notes ?? "none")'")
        } catch {
            // Handle processing error
            isProcessing = false
            processingError = error.localizedDescription
            recording.processingStatus = .failed

            print("Voice processing failed: \(error)")

            // Show error to user (you could show an alert here)
            // For now, fall back to manual entry with empty fields
            processedTitle = ""
            processedNotes = "Failed to process audio: \(error.localizedDescription)"
            showingProcessingSheet = true
        }
    }

    private func saveActivity() {
        let activity = Activity(title: processedTitle, date: Date())
        activity.notes = processedNotes.isEmpty ? nil : processedNotes
        activity.syncStatus = .pending

        // TODO: Handle context matching from API response if needed
        // The API can return a context suggestion that we could match to local contexts

        modelContext.insert(activity)

        // Immediately sync the new activity to server
        Task {
            let syncEngine = SyncEngine(modelContext: modelContext)
            do {
                try await syncEngine.syncSingleActivity(activity)
                print("VoiceRecordingView: Successfully synced voice-created activity to server")
            } catch {
                print("VoiceRecordingView: Failed to sync voice-created activity: \(error)")
                // Activity remains marked as pending and will sync later
            }
        }

        dismiss()
    }
}

struct AudioWaveformView: View {
    let audioLevel: Float
    @State private var bars: [CGFloat] = Array(repeating: 0.2, count: 30)

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<bars.count, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.red)
                    .frame(width: 6, height: CGFloat.random(in: 10...50) * CGFloat(audioLevel + 0.2))
                    .animation(.easeInOut(duration: 0.1), value: audioLevel)
            }
        }
        .onAppear {
            Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
                bars = bars.map { _ in CGFloat.random(in: 0.2...1.0) }
            }
        }
    }
}

struct ProcessingResultView: View {
    @Binding var title: String
    @Binding var notes: String
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colorScheme
    let onSave: () -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Processed Title")) {
                    TextField("Activity title", text: $title)
                }

                Section(header: Text("Processed Notes")) {
                    ZStack {
                        Color.adaptiveQuaternaryBackground(colorScheme)
                            .cornerRadius(8)
                        TextEditor(text: $notes)
                            .frame(minHeight: 100)
                            .background(Color.clear)
                    }
                }
            }
            .navigationTitle("Review & Save")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        onSave()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

#Preview {
    VoiceRecordingView()
        .modelContainer(for: [VoiceRecording.self, Activity.self], inMemory: true)
}