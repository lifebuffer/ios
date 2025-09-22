import ActivityKit
import WidgetKit
import SwiftUI

@available(iOS 16.1, *)
struct TimerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TimerActivityAttributes.self) { context in
            // Lock screen/banner UI
            LockScreenTimerView(context: context)
        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded UI when user long-presses the Dynamic Island
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 4) {
                            Image(systemName: context.state.isRunning ? "play.fill" : "pause.fill")
                                .foregroundColor(context.state.isRunning ? .green : .orange)
                                .font(.caption)
                            Text(context.state.isRunning ? "Running" : "Paused")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        Text(context.state.activityTitle)
                            .font(.caption)
                            .lineLimit(2)
                            .fontWeight(.medium)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("Timer")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Text(context.state.formattedTime)
                            .font(.title3)
                            .fontWeight(.semibold)
                            .monospacedDigit()
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Image(systemName: "timer")
                            .foregroundColor(.orange)
                            .font(.title2)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("LifeBuffer Timer")
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundColor(.primary)

                            HStack(spacing: 4) {
                                Circle()
                                    .fill(context.state.isRunning ? .green : .orange)
                                    .frame(width: 6, height: 6)
                                Text(context.state.isRunning ? "Active" : "Paused")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }

                        Spacer()

                        Text(context.state.formattedTime)
                            .font(.title2)
                            .fontWeight(.bold)
                            .monospacedDigit()
                            .foregroundColor(.primary)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                }
            } compactLeading: {
                // Leading part of the compact Dynamic Island UI
                Image(systemName: context.state.isRunning ? "play.fill" : "pause.fill")
                    .foregroundColor(context.state.isRunning ? .green : .orange)
                    .font(.system(size: 12))
            } compactTrailing: {
                // Trailing part of the compact Dynamic Island UI
                Text(context.state.formattedTime)
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundColor(.primary)
            } minimal: {
                // The most minimal Dynamic Island UI
                Image(systemName: "timer")
                    .foregroundColor(.orange)
                    .font(.system(size: 12))
            }
        }
    }
}

struct LockScreenTimerView: View {
    let context: ActivityViewContext<TimerActivityAttributes>

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: context.state.isRunning ? "play.fill" : "pause.fill")
                    .foregroundColor(context.state.isRunning ? .green : .orange)
                    .font(.headline)

                Text(context.state.activityTitle)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .lineLimit(2)

                Spacer()
            }

            HStack {
                VStack(alignment: .leading) {
                    Text("Timer")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(context.state.formattedTime)
                        .font(.title2)
                        .fontWeight(.semibold)
                        .monospacedDigit()
                }

                Spacer()

                VStack(alignment: .trailing) {
                    Text("Status")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(context.state.isRunning ? "Running" : "Paused")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(context.state.isRunning ? .green : .orange)
                }
            }
        }
        .padding()
        .background(.regularMaterial)
        .cornerRadius(16)
    }
}

@main
struct LifeBufferWidgetBundle: WidgetBundle {
    var body: some Widget {
        if #available(iOS 16.1, *) {
            TimerLiveActivity()
        }
    }
}