import Foundation

public enum DateKeyFormatter {
    private static let formatter: DateFormatter = {
        let df = DateFormatter()
        df.calendar = Calendar.current
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = TimeZone.current
        df.dateFormat = "yyyy-MM-dd"
        return df
    }()

    public static func key(for date: Date = Date()) -> String {
        formatter.string(from: date)
    }

    public static func date(from key: String) -> Date? {
        formatter.date(from: key)
    }

    public static func last7DateKeys(endingAt reference: Date = Date()) -> [String] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: reference)
        return (0..<7).reversed().compactMap { offset in
            cal.date(byAdding: .day, value: -offset, to: today).map { key(for: $0) }
        }
    }

    public static func shortVietnameseWeekday(for dateKey: String) -> String {
        guard let date = date(from: dateKey) else { return dateKey }
        if Calendar.current.isDateInToday(date) {
            return "H.nay"
        }
        let weekday = Calendar.current.component(.weekday, from: date)
        switch weekday {
        case 1: return "CN"
        case 2: return "T2"
        case 3: return "T3"
        case 4: return "T4"
        case 5: return "T5"
        case 6: return "T6"
        case 7: return "T7"
        default: return ""
        }
    }
}

public struct UsageSessionLog: Identifiable, Codable, Equatable {
    public var id: UUID
    public var appID: UUID
    public var appName: String
    public var startedAt: Date
    public var endedAt: Date
    public var durationSeconds: Int
    public var dateKey: String
    public var stoppedOnTime: Bool
    public var earnedStar: Bool

    public init(
        id: UUID = UUID(),
        appID: UUID,
        appName: String,
        startedAt: Date,
        endedAt: Date,
        durationSeconds: Int,
        dateKey: String? = nil,
        stoppedOnTime: Bool,
        earnedStar: Bool
    ) {
        self.id = id
        self.appID = appID
        self.appName = appName
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.durationSeconds = max(0, durationSeconds)
        self.dateKey = dateKey ?? DateKeyFormatter.key(for: startedAt)
        self.stoppedOnTime = stoppedOnTime
        self.earnedStar = earnedStar
    }
}

public struct ActiveSession: Identifiable, Codable, Equatable {
    public var id: UUID
    public var appID: UUID
    public var appName: String
    public var symbolName: String
    public var colorHex: String
    public var startedAt: Date
    public var plannedEndAt: Date
    /// Thời lượng được cấp cho phiên này (giây), luôn <= phần còn lại của hạn mức ngày
    public var allocatedSeconds: Int
    public var dateKey: String
    public var fiveMinWarned: Bool
    public var oneMinWarned: Bool
    public var requestedExtraTime: Bool

    public init(
        id: UUID = UUID(),
        appID: UUID,
        appName: String,
        symbolName: String,
        colorHex: String,
        startedAt: Date = Date(),
        allocatedSeconds: Int,
        dateKey: String? = nil,
        fiveMinWarned: Bool = false,
        oneMinWarned: Bool = false,
        requestedExtraTime: Bool = false
    ) {
        self.id = id
        self.appID = appID
        self.appName = appName
        self.symbolName = symbolName
        self.colorHex = colorHex
        self.startedAt = startedAt
        let safeSeconds = max(1, allocatedSeconds)
        self.allocatedSeconds = safeSeconds
        self.plannedEndAt = startedAt.addingTimeInterval(TimeInterval(safeSeconds))
        self.dateKey = dateKey ?? DateKeyFormatter.key(for: startedAt)
        self.fiveMinWarned = fiveMinWarned
        self.oneMinWarned = oneMinWarned
        self.requestedExtraTime = requestedExtraTime
    }

    public func elapsedSeconds(at now: Date = Date()) -> Int {
        max(0, min(allocatedSeconds, Int(now.timeIntervalSince(startedAt))))
    }

    public func remainingSeconds(at now: Date = Date()) -> Int {
        max(0, Int(ceil(plannedEndAt.timeIntervalSince(now))))
    }

    public func progress(at now: Date = Date()) -> Double {
        guard allocatedSeconds > 0 else { return 1.0 }
        let elapsed = max(0, now.timeIntervalSince(startedAt))
        return min(1.0, elapsed / Double(allocatedSeconds))
    }

    public func isExpired(at now: Date = Date()) -> Bool {
        now >= plannedEndAt
    }
}

public struct DailyUsagePoint: Identifiable, Equatable {
    public var id: String { dateKey }
    public let dateKey: String
    public let label: String
    public let totalMinutes: Double
    public let isToday: Bool
}

public struct AppUsageBreakdown: Identifiable, Equatable {
    public var id: UUID { appID }
    public let appID: UUID
    public let appName: String
    public let symbolName: String
    public let colorHex: String
    public let minutes: Double
    public let dailyLimitMinutes: Int
}
