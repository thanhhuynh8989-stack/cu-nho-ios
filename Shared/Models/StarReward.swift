import Foundation

public struct StarTransaction: Identifiable, Codable, Equatable {
    public var id: UUID
    public var date: Date
    public var delta: Int
    public var reason: String
    public var appName: String?

    public init(
        id: UUID = UUID(),
        date: Date = Date(),
        delta: Int,
        reason: String,
        appName: String? = nil
    ) {
        self.id = id
        self.date = date
        self.delta = delta
        self.reason = reason
        self.appName = appName
    }
}

public struct FamilyReward: Identifiable, Codable, Equatable {
    public var id: UUID
    public var title: String
    public var icon: String
    public var starCost: Int
    public var timesRedeemed: Int

    public init(
        id: UUID = UUID(),
        title: String,
        icon: String = "gift.fill",
        starCost: Int,
        timesRedeemed: Int = 0
    ) {
        self.id = id
        self.title = title
        self.icon = icon
        self.starCost = max(1, starCost)
        self.timesRedeemed = max(0, timesRedeemed)
    }

    public static let defaults: [FamilyReward] = [
        FamilyReward(title: "Chọn truyện đọc trước giờ ngủ", icon: "book.closed.fill", starCost: 3),
        FamilyReward(title: "Chọn món ăn yêu thích cuối tuần", icon: "fork.knife", starCost: 5),
        FamilyReward(title: "Đi công viên hoặc đạp xe", icon: "bicycle", starCost: 8),
        FamilyReward(title: "Chọn 1 món đồ chơi / sách mới", icon: "gift.fill", starCost: 12)
    ]
}

public struct StarProgressState: Codable, Equatable {
    public var balance: Int
    public var lifetimeEarned: Int
    public var currentStreakDays: Int
    public var lastEarnedDateKey: String?
    public var transactions: [StarTransaction]
    public var rewards: [FamilyReward]

    public init(
        balance: Int = 0,
        lifetimeEarned: Int = 0,
        currentStreakDays: Int = 0,
        lastEarnedDateKey: String? = nil,
        transactions: [StarTransaction] = [],
        rewards: [FamilyReward] = FamilyReward.defaults
    ) {
        self.balance = max(0, balance)
        self.lifetimeEarned = max(0, lifetimeEarned)
        self.currentStreakDays = max(0, currentStreakDays)
        self.lastEarnedDateKey = lastEarnedDateKey
        self.transactions = transactions
        self.rewards = rewards
    }

    public mutating func awardStars(_ count: Int, reason: String, appName: String? = nil, on date: Date = Date()) {
        guard count > 0 else { return }
        balance += count
        lifetimeEarned += count

        let todayKey = DateKeyFormatter.key(for: date)
        if lastEarnedDateKey != todayKey {
            if let prevKey = lastEarnedDateKey,
               let prevDate = DateKeyFormatter.date(from: prevKey),
               let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Calendar.current.startOfDay(for: date)),
               Calendar.current.isDate(prevDate, inSameDayAs: yesterday) {
                currentStreakDays += 1
            } else {
                currentStreakDays = 1
            }
            lastEarnedDateKey = todayKey
        }

        transactions.insert(
            StarTransaction(date: date, delta: count, reason: reason, appName: appName),
            at: 0
        )
        if transactions.count > 120 {
            transactions = Array(transactions.prefix(120))
        }
    }

    @discardableResult
    public mutating func redeem(rewardID: UUID, on date: Date = Date()) -> Bool {
        guard let idx = rewards.firstIndex(where: { $0.id == rewardID }) else { return false }
        let cost = rewards[idx].starCost
        guard balance >= cost else { return false }
        balance -= cost
        rewards[idx].timesRedeemed += 1
        transactions.insert(
            StarTransaction(date: date, delta: -cost, reason: "Đổi quà: \(rewards[idx].title)"),
            at: 0
        )
        return true
    }
}
