import Foundation

#if canImport(ActivityKit)
import ActivityKit

public enum SessionVisualPhase: String, Codable, Hashable {
    case calm
    case fiveMinWarning
    case oneMinWarning
    case timeUp

    public var badgeText: String {
        switch self {
        case .calm: return "Đang xem ngoan"
        case .fiveMinWarning: return "Còn 5 phút nữa"
        case .oneMinWarning: return "Sắp hết giờ rồi"
        case .timeUp: return "Nghỉ mắt thôi nào"
        }
    }
}

public struct CuNhoSessionAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var endDate: Date
        public var remainingDailyMinutesAfter: Int
        public var phase: SessionVisualPhase

        public init(
            endDate: Date,
            remainingDailyMinutesAfter: Int,
            phase: SessionVisualPhase
        ) {
            self.endDate = endDate
            self.remainingDailyMinutesAfter = remainingDailyMinutesAfter
            self.phase = phase
        }
    }

    public var appName: String
    public var symbolName: String
    public var colorHex: String
    public var childName: String

    public init(
        appName: String,
        symbolName: String,
        colorHex: String,
        childName: String
    ) {
        self.appName = appName
        self.symbolName = symbolName
        self.colorHex = colorHex
        self.childName = childName
    }
}
#endif
