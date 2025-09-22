import Foundation
import ActivityKit

@available(iOS 16.1, *)
public struct TimerActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var elapsedTime: TimeInterval
        public var isRunning: Bool
        public var activityTitle: String

        public var formattedTime: String {
            let minutes = Int(elapsedTime) / 60
            let seconds = Int(elapsedTime) % 60
            return String(format: "%d:%02d", minutes, seconds)
        }

        public init(elapsedTime: TimeInterval, isRunning: Bool, activityTitle: String) {
            self.elapsedTime = elapsedTime
            self.isRunning = isRunning
            self.activityTitle = activityTitle
        }
    }

    public var activityTitle: String

    public init(activityTitle: String) {
        self.activityTitle = activityTitle
    }
}