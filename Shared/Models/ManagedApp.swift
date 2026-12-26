import Foundation

public struct ManagedApp: Identifiable, Codable, Equatable, Hashable {
    public var id: UUID
    public var name: String
    public var symbolName: String
    public var colorHex: String
    /// Tổng hạn mức tối đa mỗi ngày (phút)
    public var dailyLimitMinutes: Int
    /// Hạn mức mỗi phiên sử dụng (phút), luôn <= dailyLimitMinutes
    public var sessionLimitMinutes: Int
    public var isEnabled: Bool
    public var isManuallyLocked: Bool
    /// Thời gian phụ huynh duyệt thêm trong ngày hiện tại (phút)
    public var extraGrantedTodayMinutes: Int
    public var extraGrantedDateKey: String
    public var customGentleMessage: String

    public init(
        id: UUID = UUID(),
        name: String,
        symbolName: String = "app.fill",
        colorHex: String = "#6366F1",
        dailyLimitMinutes: Int = 45,
        sessionLimitMinutes: Int = 15,
        isEnabled: Bool = true,
        isManuallyLocked: Bool = false,
        extraGrantedTodayMinutes: Int = 0,
        extraGrantedDateKey: String = "",
        customGentleMessage: String = ""
    ) {
        self.id = id
        self.name = name
        self.symbolName = symbolName
        self.colorHex = colorHex
        let safeDaily = max(1, dailyLimitMinutes)
        self.dailyLimitMinutes = safeDaily
        self.sessionLimitMinutes = max(1, min(sessionLimitMinutes, safeDaily))
        self.isEnabled = isEnabled
        self.isManuallyLocked = isManuallyLocked
        self.extraGrantedTodayMinutes = max(0, extraGrantedTodayMinutes)
        self.extraGrantedDateKey = extraGrantedDateKey
        self.customGentleMessage = customGentleMessage
    }

    /// Đảm bảo hạn mức phiên không bao giờ vượt quá hạn mức ngày
    public var clampedSessionLimitMinutes: Int {
        max(1, min(sessionLimitMinutes, dailyLimitMinutes))
    }

    /// Tổng hạn mức ngày thực tế (bao gồm thời gian bố mẹ duyệt thêm trong ngày, nếu có)
    public func effectiveDailyLimitMinutes(for dateKey: String) -> Int {
        let extra = (extraGrantedDateKey == dateKey) ? extraGrantedTodayMinutes : 0
        return dailyLimitMinutes + extra
    }

    /// Số phiên ước tính tối đa trong ngày (làm tròn lên cho phần dư cuối)
    public var estimatedSessionsPerDay: Int {
        let session = max(1, clampedSessionLimitMinutes)
        return max(1, Int(ceil(Double(dailyLimitMinutes) / Double(session))))
    }

    /// Chuỗi tóm tắt trực quan cho phụ huynh
    public var budgetSummaryText: String {
        let session = clampedSessionLimitMinutes
        let fullSessions = dailyLimitMinutes / session
        let remainder = dailyLimitMinutes % session
        if remainder == 0 {
            return "\(fullSessions) phiên × \(session) phút = \(dailyLimitMinutes) phút/ngày"
        } else {
            return "\(fullSessions) phiên \(session)p + 1 phiên \(remainder)p = \(dailyLimitMinutes) phút/ngày"
        }
    }
}

public extension ManagedApp {
    struct Preset: Identifiable, Hashable {
        public let id: String
        public let name: String
        public let symbolName: String
        public let colorHex: String
        public let defaultDailyMinutes: Int
        public let defaultSessionMinutes: Int
    }

    static let presets: [Preset] = [
        Preset(id: "youtube-kids", name: "YouTube Kids", symbolName: "play.tv.fill", colorHex: "#EF4444", defaultDailyMinutes: 45, defaultSessionMinutes: 15),
        Preset(id: "youtube", name: "YouTube", symbolName: "play.rectangle.fill", colorHex: "#DC2626", defaultDailyMinutes: 40, defaultSessionMinutes: 15),
        Preset(id: "roblox", name: "Roblox", symbolName: "gamecontroller.fill", colorHex: "#6366F1", defaultDailyMinutes: 45, defaultSessionMinutes: 15),
        Preset(id: "minecraft", name: "Minecraft", symbolName: "cube.fill", colorHex: "#10B981", defaultDailyMinutes: 45, defaultSessionMinutes: 20),
        Preset(id: "tiktok", name: "TikTok", symbolName: "music.note.tv.fill", colorHex: "#EC4899", defaultDailyMinutes: 30, defaultSessionMinutes: 10),
        Preset(id: "safari", name: "Safari", symbolName: "safari.fill", colorHex: "#3B82F6", defaultDailyMinutes: 30, defaultSessionMinutes: 15),
        Preset(id: "netflix", name: "Netflix", symbolName: "film.fill", colorHex: "#E11D48", defaultDailyMinutes: 60, defaultSessionMinutes: 30),
        Preset(id: "duolingo", name: "Duolingo", symbolName: "book.fill", colorHex: "#22C55E", defaultDailyMinutes: 45, defaultSessionMinutes: 20),
        Preset(id: "games", name: "Trò chơi khác", symbolName: "sparkles.tv.fill", colorHex: "#F59E0B", defaultDailyMinutes: 30, defaultSessionMinutes: 15)
    ]

    static let defaultStarterApps: [ManagedApp] = [
        ManagedApp(
            name: "YouTube Kids",
            symbolName: "play.tv.fill",
            colorHex: "#EF4444",
            dailyLimitMinutes: 45,
            sessionLimitMinutes: 15
        ),
        ManagedApp(
            name: "Roblox",
            symbolName: "gamecontroller.fill",
            colorHex: "#6366F1",
            dailyLimitMinutes: 30,
            sessionLimitMinutes: 15
        )
    ]
}
