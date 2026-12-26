import Foundation

#if canImport(ActivityKit)
import ActivityKit
#endif

@MainActor
public final class LiveActivityManager {
    public static let shared = LiveActivityManager()
    private init() {}

    public func startActivity(
        for session: ActiveSession,
        childName: String,
        remainingDailyMinutesAfter: Int
    ) {
        #if canImport(ActivityKit)
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        // End any stale activities first
        endAllActivities()

        let attributes = CuNhoSessionAttributes(
            appName: session.appName,
            symbolName: session.symbolName,
            colorHex: session.colorHex,
            childName: childName
        )
        let phase = Self.phase(forRemainingSeconds: session.remainingSeconds())
        let state = CuNhoSessionAttributes.ContentState(
            endDate: session.plannedEndAt,
            remainingDailyMinutesAfter: max(0, remainingDailyMinutesAfter),
            phase: phase
        )
        let content = ActivityContent(state: state, staleDate: session.plannedEndAt.addingTimeInterval(600))
        do {
            _ = try Activity<CuNhoSessionAttributes>.request(
                attributes: attributes,
                content: content,
                pushType: nil
            )
        } catch {
            // Gracefully ignored when running without Widget Extension (NoExtensions IPA)
        }
        #endif
    }

    public func updateActivity(
        endDate: Date,
        remainingSeconds: Int,
        remainingDailyMinutesAfter: Int
    ) {
        #if canImport(ActivityKit)
        let phase = Self.phase(forRemainingSeconds: remainingSeconds)
        let state = CuNhoSessionAttributes.ContentState(
            endDate: endDate,
            remainingDailyMinutesAfter: max(0, remainingDailyMinutesAfter),
            phase: phase
        )
        let content = ActivityContent(state: state, staleDate: endDate.addingTimeInterval(600))
        Task {
            for activity in Activity<CuNhoSessionAttributes>.activities {
                await activity.update(content)
            }
        }
        #endif
    }

    public func endAllActivities() {
        #if canImport(ActivityKit)
        Task {
            for activity in Activity<CuNhoSessionAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
        #endif
    }

    #if canImport(ActivityKit)
    private static func phase(forRemainingSeconds seconds: Int) -> SessionVisualPhase {
        if seconds <= 0 { return .timeUp }
        if seconds <= 60 { return .oneMinWarning }
        if seconds <= 300 { return .fiveMinWarning }
        return .calm
    }
    #endif
}
