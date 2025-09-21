import Foundation
import SwiftData

enum ProcessingStatus: Int16, Codable {
    case pending = 0
    case processing = 1
    case completed = 2
    case failed = 3
}

@Model
final class VoiceRecording {
    var id: UUID = UUID()
    var audioData: Data
    var duration: Double
    var createdAt: Date
    var processedTitle: String?
    var processedNotes: String?
    var processingStatusRaw: Int16

    @Transient
    var processingStatus: ProcessingStatus {
        get { ProcessingStatus(rawValue: processingStatusRaw) ?? .pending }
        set { processingStatusRaw = newValue.rawValue }
    }

    @Transient
    var formattedDuration: String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    init(audioData: Data, duration: Double) {
        self.audioData = audioData
        self.duration = duration
        self.createdAt = Date()
        self.processingStatusRaw = ProcessingStatus.pending.rawValue
    }
}