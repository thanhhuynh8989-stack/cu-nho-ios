import WidgetKit
import SwiftUI
import ActivityKit

@main
struct CuNhoLiveActivityBundle: WidgetBundle {
    var body: some Widget {
        CuNhoSessionLiveActivity()
    }
}

struct CuNhoSessionLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: CuNhoSessionAttributes.self) { context in
            // Giao diện Màn hình khóa (Lock Screen / Notification Center Banner)
            lockScreenView(context: context)
                .activityBackgroundTint(Color(red: 0.96, green: 0.95, blue: 1.0))
                .activitySystemActionForegroundColor(Color(red: 0.25, green: 0.22, blue: 0.45))
                .widgetURL(URL(string: "cunho://shield"))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 6) {
                        Image(systemName: context.attributes.symbolName)
                            .foregroundStyle(phaseColor(for: context.state.phase))
                        Text(context.attributes.appName)
                            .font(.caption.weight(.bold))
                            .lineLimit(1)
                    }
                }

                DynamicIslandExpandedRegion(.trailing) {
                    countdownText(endDate: context.state.endDate, phase: context.state.phase)
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(phaseColor(for: context.state.phase))
                }

                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Label(context.state.phase.badgeText, systemImage: phaseIcon(for: context.state.phase))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(phaseColor(for: context.state.phase))
                        Spacer()
                        Text("Còn sau phiên: \(context.state.remainingDailyMinutesAfter)p")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 4)
                }
            } compactLeading: {
                Image(systemName: phaseIcon(for: context.state.phase))
                    .foregroundStyle(phaseColor(for: context.state.phase))
            } compactTrailing: {
                countdownText(endDate: context.state.endDate, phase: context.state.phase)
                    .font(.caption2.weight(.bold).monospacedDigit())
                    .foregroundStyle(phaseColor(for: context.state.phase))
                    .frame(maxWidth: 46)
            } minimal: {
                Image(systemName: phaseIcon(for: context.state.phase))
                    .foregroundStyle(phaseColor(for: context.state.phase))
            }
            .widgetURL(URL(string: "cunho://shield"))
        }
    }

    @ViewBuilder
    private func lockScreenView(context: ActivityViewContext<CuNhoSessionAttributes>) -> some View {
        let color = phaseColor(for: context.state.phase)
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.18))
                    .frame(width: 44, height: 44)
                Image(systemName: phaseIcon(for: context.state.phase))
                    .font(.title3)
                    .foregroundStyle(color)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(context.attributes.appName)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(Color(red: 0.18, green: 0.15, blue: 0.30))
                    Text("• \(context.attributes.childName)")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                Text(context.state.phase.badgeText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(color)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                countdownText(endDate: context.state.endDate, phase: context.state.phase)
                    .font(.system(.title2, design: .rounded).weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(color)
                Text("còn lại phiên")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    @ViewBuilder
    private func countdownText(endDate: Date, phase: SessionVisualPhase) -> some View {
        if phase == .timeUp || endDate <= Date() {
            Text("00:00")
        } else {
            Text(timerInterval: Date()...endDate, countsDown: true)
        }
    }

    private func phaseColor(for phase: SessionVisualPhase) -> Color {
        switch phase {
        case .calm: return Color(red: 0.06, green: 0.72, blue: 0.50)
        case .fiveMinWarning: return Color(red: 0.96, green: 0.62, blue: 0.04)
        case .oneMinWarning: return Color(red: 0.95, green: 0.25, blue: 0.37)
        case .timeUp: return Color(red: 0.48, green: 0.44, blue: 0.85)
        }
    }

    private func phaseIcon(for phase: SessionVisualPhase) -> String {
        switch phase {
        case .calm: return "hourglass"
        case .fiveMinWarning: return "bell.badge.fill"
        case .oneMinWarning: return "star.fill"
        case .timeUp: return "moon.stars.fill"
        }
    }
}
