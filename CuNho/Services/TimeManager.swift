import Foundation
import SwiftUI
import Combine

public enum ShieldReason: Equatable {
    case sessionEnded
    case dailyLimitReached
    case globalDailyCapReached
    case manuallyLocked

    public var badgeText: String {
        switch self {
        case .sessionEnded: return "Hết giờ phiên này"
        case .dailyLimitReached: return "Đã đủ giờ hôm nay"
        case .globalDailyCapReached: return "Đã đủ tổng giờ trong ngày"
        case .manuallyLocked: return "Đang tạm khóa nghỉ ngơi"
        }
    }
}

public enum SessionStartOutcome: Equatable {
    case started(allocatedSeconds: Int, remainingDailyAfterSeconds: Int)
    case alreadyRunning(remainingSeconds: Int)
    case blocked(reason: ShieldReason)
}

@MainActor
public final class TimeManager: ObservableObject {
    public static let shared = TimeManager()

    @Published public var managedApps: [ManagedApp] = []
    @Published public var settings: AppSettings = AppSettings()
    @Published public var sessionLogs: [UsageSessionLog] = []
    @Published public var activeSession: ActiveSession?
    @Published public var starState: StarProgressState = StarProgressState()

    /// Trạng thái màn hình khóa dịu nhẹ cho bé
    @Published public var activeShieldApp: ManagedApp?
    @Published public var shieldReason: ShieldReason = .sessionEnded
    @Published public var isShieldPresented: Bool = false

    /// Banner nhắc nhẹ trong app khi còn 5 phút / 1 phút
    @Published public var gentleToastMessage: String?
    /// Hiệu ứng chúc mừng nhận sao thưởng
    @Published public var recentStarCelebration: String?
    /// Nhịp cập nhật UI mỗi giây
    @Published public var now: Date = Date()

    private let storage = AppStoreStorage.shared
    private var tickerCancellable: AnyCancellable?

    private init() {
        reloadFromStorage()
        startTicker()
    }

    public func reloadFromStorage() {
        let snapshot = storage.load()
        self.managedApps = snapshot.managedApps
        self.settings = snapshot.settings
        self.sessionLogs = snapshot.sessionLogs
        self.activeSession = snapshot.activeSession
        self.starState = snapshot.starState
        self.now = Date()
        reconcileActiveSessionIfNeeded(at: self.now)
    }

    public func save() {
        let snapshot = PersistedAppState(
            managedApps: managedApps,
            settings: settings,
            sessionLogs: sessionLogs,
            activeSession: activeSession,
            starState: starState
        )
        storage.save(snapshot)
    }

    private func startTicker() {
        tickerCancellable?.cancel()
        tickerCancellable = Timer.publish(every: 1.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] currentDate in
                guard let self else { return }
                self.now = currentDate
                self.reconcileActiveSessionIfNeeded(at: currentDate)
            }
    }

    // MARK: - Core Time Budget Calculations (Session <= Daily Guarantee)

    public func usedSecondsToday(for appID: UUID, at date: Date = Date()) -> Int {
        let todayKey = DateKeyFormatter.key(for: date)
        let logged = sessionLogs
            .filter { $0.appID == appID && $0.dateKey == todayKey }
            .reduce(0) { $0 + $1.durationSeconds }
        let activeElapsed: Int
        if let active = activeSession, active.appID == appID, active.dateKey == todayKey {
            activeElapsed = active.elapsedSeconds(at: date)
        } else {
            activeElapsed = 0
        }
        return logged + activeElapsed
    }

    public func totalUsedSecondsToday(at date: Date = Date()) -> Int {
        let todayKey = DateKeyFormatter.key(for: date)
        let logged = sessionLogs
            .filter { $0.dateKey == todayKey }
            .reduce(0) { $0 + $1.durationSeconds }
        let activeElapsed: Int
        if let active = activeSession, active.dateKey == todayKey {
            activeElapsed = active.elapsedSeconds(at: date)
        } else {
            activeElapsed = 0
        }
        return logged + activeElapsed
    }

    public func remainingGlobalDailySeconds(at date: Date = Date()) -> Int? {
        guard settings.globalDailyCapEnabled else { return nil }
        let capSeconds = settings.globalDailyCapMinutes * 60
        return max(0, capSeconds - totalUsedSecondsToday(at: date))
    }

    public func remainingDailySeconds(for app: ManagedApp, at date: Date = Date()) -> Int {
        let todayKey = DateKeyFormatter.key(for: date)
        let appDailySeconds = app.effectiveDailyLimitMinutes(for: todayKey) * 60
        let appRemaining = max(0, appDailySeconds - usedSecondsToday(for: app.id, at: date))
        if let globalRemaining = remainingGlobalDailySeconds(at: date) {
            return min(appRemaining, globalRemaining)
        }
        return appRemaining
    }

    /// Thời lượng tối đa cho phiên kế tiếp: LUÔN <= hạn mức phiên VÀ <= thời gian còn lại trong ngày
    public func nextSessionAllocationSeconds(for app: ManagedApp, at date: Date = Date()) -> Int {
        let dailyRemaining = remainingDailySeconds(for: app, at: date)
        let sessionLimitSec = app.clampedSessionLimitMinutes * 60
        return max(0, min(sessionLimitSec, dailyRemaining))
    }

    public func blockReason(for app: ManagedApp, at date: Date = Date()) -> ShieldReason? {
        if app.isManuallyLocked {
            return .manuallyLocked
        }
        let todayKey = DateKeyFormatter.key(for: date)
        let appDailySeconds = app.effectiveDailyLimitMinutes(for: todayKey) * 60
        let appRemaining = max(0, appDailySeconds - usedSecondsToday(for: app.id, at: date))
        if appRemaining <= 0 {
            return .dailyLimitReached
        }
        if let globalRemaining = remainingGlobalDailySeconds(at: date), globalRemaining <= 0 {
            return .globalDailyCapReached
        }
        return nil
    }

    // MARK: - Session Control

    @discardableResult
    public func startOrCheckSession(for app: ManagedApp, at date: Date = Date()) -> SessionStartOutcome {
        reconcileActiveSessionIfNeeded(at: date)

        guard app.isEnabled else {
            return .started(allocatedSeconds: app.clampedSessionLimitMinutes * 60, remainingDailyAfterSeconds: 0)
        }

        // Nếu ứng dụng này đang chạy và chưa hết giờ -> tiếp tục phiên
        if let active = activeSession, active.appID == app.id, !active.isExpired(at: date) {
            return .alreadyRunning(remainingSeconds: active.remainingSeconds(at: date))
        }

        // Nếu đang có phiên của ứng dụng khác -> kết thúc phiên cũ trước khi tính ngân sách mới
        if activeSession != nil {
            stopActiveSession(awardStarIfEligible: false, at: date)
        }

        // Kiểm tra điều kiện khóa / hết hạn mức ngày
        if let reason = blockReason(for: app, at: date) {
            presentShield(for: app, reason: reason)
            return .blocked(reason: reason)
        }

        let allocation = nextSessionAllocationSeconds(for: app, at: date)
        guard allocation > 0 else {
            presentShield(for: app, reason: .dailyLimitReached)
            return .blocked(reason: .dailyLimitReached)
        }

        let remainingAfterSec = max(0, remainingDailySeconds(for: app, at: date) - allocation)
        let newSession = ActiveSession(
            appID: app.id,
            appName: app.name,
            symbolName: app.symbolName,
            colorHex: app.colorHex,
            startedAt: date,
            allocatedSeconds: allocation,
            fiveMinWarned: allocation <= 300,
            oneMinWarned: allocation <= 60
        )

        activeSession = newSession
        isShieldPresented = false
        activeShieldApp = nil
        save()

        GentleNotificationService.shared.scheduleSessionReminders(
            for: newSession,
            settings: settings,
            customAppMessage: app.customGentleMessage
        )
        LiveActivityManager.shared.startActivity(
            for: newSession,
            childName: settings.childName,
            remainingDailyMinutesAfter: remainingAfterSec / 60
        )

        return .started(allocatedSeconds: allocation, remainingDailyAfterSeconds: remainingAfterSec)
    }

    public func stopActiveSession(awardStarIfEligible: Bool, at date: Date = Date()) {
        guard let session = activeSession else { return }

        let elapsed = max(1, session.elapsedSeconds(at: date))
        let remaining = session.remainingSeconds(at: date)
        // Bé dừng đúng giờ nếu tự tắt khi còn <= 90s hoặc khi vừa hết giờ mà không đòi thêm giờ
        let eligibleForStar = awardStarIfEligible
            && settings.autoAwardStarOnTime
            && !session.requestedExtraTime
            && (elapsed >= 60 || session.isExpired(at: date))
            && remaining <= max(90, session.allocatedSeconds)

        let log = UsageSessionLog(
            appID: session.appID,
            appName: session.appName,
            startedAt: session.startedAt,
            endedAt: date,
            durationSeconds: elapsed,
            dateKey: session.dateKey,
            stoppedOnTime: !session.requestedExtraTime,
            earnedStar: eligibleForStar
        )
        sessionLogs.insert(log, at: 0)
        if sessionLogs.count > 400 {
            sessionLogs = Array(sessionLogs.prefix(400))
        }

        if eligibleForStar {
            starState.awardStars(
                1,
                reason: "Dừng \(session.appName) đúng giờ thật ngoan!",
                appName: session.appName,
                on: date
            )
            recentStarCelebration = "+1 ⭐ cho \(settings.childName) vì đã nghỉ mắt đúng giờ!"
        }

        activeSession = nil
        GentleNotificationService.shared.cancelSessionReminders()
        LiveActivityManager.shared.endAllActivities()
        save()
    }

    /// Bé bấm nút "Con tắt ngay & Nhận ⭐" trên màn hình khóa dịu nhẹ
    public func childAcceptedGentleLock() {
        if activeSession != nil {
            stopActiveSession(awardStarIfEligible: true)
        }
        isShieldPresented = false
        activeShieldApp = nil
        save()
    }

    /// Phụ huynh duyệt thêm thời gian sau khi xác thực Face ID / PIN
    public func grantExtraTime(
        minutes: Int,
        for app: ManagedApp,
        extendDailyLimit: Bool,
        at date: Date = Date()
    ) {
        let safeMinutes = max(1, minutes)
        let todayKey = DateKeyFormatter.key(for: date)

        // Nếu phiên hiện tại đã hết giờ -> ghi log trước
        if var active = activeSession {
            active.requestedExtraTime = true
            activeSession = active
            stopActiveSession(awardStarIfEligible: false, at: date)
        }

        guard let index = managedApps.firstIndex(where: { $0.id == app.id }) else { return }
        managedApps[index].isManuallyLocked = false

        var updatedApp = managedApps[index]
        let dailyRemaining = remainingDailySeconds(for: updatedApp, at: date)
        let requestedSeconds = safeMinutes * 60

        let grantSeconds: Int
        if extendDailyLimit {
            // Tăng hạn mức bổ sung riêng hôm nay vừa đủ cho số phút bố mẹ duyệt thêm
            let deficitSeconds = max(0, requestedSeconds - dailyRemaining)
            let extraNeededMinutes = Int(ceil(Double(deficitSeconds) / 60.0))
            if extraNeededMinutes > 0 {
                if updatedApp.extraGrantedDateKey != todayKey {
                    updatedApp.extraGrantedDateKey = todayKey
                    updatedApp.extraGrantedTodayMinutes = extraNeededMinutes
                } else {
                    updatedApp.extraGrantedTodayMinutes += extraNeededMinutes
                }
                // Nếu tổng hạn mức toàn máy cũng đang chạm trần, mở rộng tạm cho hôm nay
                if settings.globalDailyCapEnabled {
                    let currentGlobalLeft = remainingGlobalDailySeconds(at: date) ?? 0
                    let globalDeficitMin = Int(ceil(Double(max(0, requestedSeconds - currentGlobalLeft)) / 60.0))
                    if globalDeficitMin > 0 {
                        settings.globalDailyCapMinutes += globalDeficitMin
                    }
                }
            }
            grantSeconds = requestedSeconds
        } else {
            // Giữ chặt hạn mức ngày: chỉ cấp tối đa phần còn lại trong ngày
            grantSeconds = min(requestedSeconds, dailyRemaining)
        }

        managedApps[index] = updatedApp
        save()

        guard grantSeconds > 0 else {
            presentShield(for: updatedApp, reason: .dailyLimitReached)
            return
        }

        let extraSession = ActiveSession(
            appID: updatedApp.id,
            appName: updatedApp.name,
            symbolName: updatedApp.symbolName,
            colorHex: updatedApp.colorHex,
            startedAt: date,
            allocatedSeconds: grantSeconds,
            fiveMinWarned: grantSeconds <= 300,
            oneMinWarned: grantSeconds <= 60,
            requestedExtraTime: true
        )
        activeSession = extraSession
        isShieldPresented = false
        activeShieldApp = nil
        save()

        let remainingAfterSec = max(0, remainingDailySeconds(for: updatedApp, at: date) - grantSeconds)
        GentleNotificationService.shared.scheduleSessionReminders(
            for: extraSession,
            settings: settings,
            customAppMessage: updatedApp.customGentleMessage
        )
        LiveActivityManager.shared.startActivity(
            for: extraSession,
            childName: settings.childName,
            remainingDailyMinutesAfter: remainingAfterSec / 60
        )
    }

    // MARK: - Foreground Reconciliation & Gentle Warnings

    public func reconcileActiveSessionIfNeeded(at date: Date = Date()) {
        guard var session = activeSession else { return }

        let remaining = session.remainingSeconds(at: date)
        let app = managedApps.first(where: { $0.id == session.appID })

        // Nhắc nhẹ 5 phút trong app
        if settings.enableFiveMinuteWarning && !session.fiveMinWarned && remaining <= 300 && remaining > 60 {
            session.fiveMinWarned = true
            activeSession = session
            gentleToastMessage = "Cú Nhỏ nhắc nhẹ: Còn 5 phút nữa cho \(session.appName) nhé \(settings.childName) 🌙"
            if settings.enableGentleSound {
                GentleNotificationService.shared.playPreviewChime(settings.selectedChime)
            }
            if let app {
                let leftDaily = max(0, remainingDailySeconds(for: app, at: date) - remaining) / 60
                LiveActivityManager.shared.updateActivity(
                    endDate: session.plannedEndAt,
                    remainingSeconds: remaining,
                    remainingDailyMinutesAfter: leftDaily
                )
            }
            save()
        }

        // Nhắc nhẹ 1 phút trong app
        if settings.enableOneMinuteWarning && !session.oneMinWarned && remaining <= 60 && remaining > 0 {
            session.oneMinWarned = true
            activeSession = session
            gentleToastMessage = "Còn 1 phút cuối cùng! Chuẩn bị tắt \(session.appName) để nhận 1 ⭐ nhé!"
            if settings.enableGentleSound {
                GentleNotificationService.shared.playPreviewChime(.kalimba)
            }
            if let app {
                let leftDaily = max(0, remainingDailySeconds(for: app, at: date) - remaining) / 60
                LiveActivityManager.shared.updateActivity(
                    endDate: session.plannedEndAt,
                    remainingSeconds: remaining,
                    remainingDailyMinutesAfter: leftDaily
                )
            }
            save()
        }

        // Hết giờ phiên!
        if session.isExpired(at: date) {
            if let app {
                let isDailyUp = remainingDailySeconds(for: app, at: date) <= 0
                let reason: ShieldReason = isDailyUp ? .dailyLimitReached : .sessionEnded
                if !isShieldPresented {
                    if settings.enableGentleSound {
                        GentleNotificationService.shared.playPreviewChime(.lullaby)
                    }
                    presentShield(for: app, reason: reason)
                }
                LiveActivityManager.shared.updateActivity(
                    endDate: session.plannedEndAt,
                    remainingSeconds: 0,
                    remainingDailyMinutesAfter: 0
                )
            }
        }
    }

    public func presentShield(for app: ManagedApp, reason: ShieldReason) {
        activeShieldApp = app
        shieldReason = reason
        isShieldPresented = true
    }

    public func presentShieldForApp(id: UUID, reason: ShieldReason) {
        if let app = managedApps.first(where: { $0.id == id }) {
            presentShield(for: app, reason: reason)
        } else if let first = managedApps.first {
            presentShield(for: first, reason: reason)
        }
    }

    public func handleDeepLink(_ url: URL) {
        guard url.scheme?.lowercased() == "cunho" else { return }
        reloadFromStorage()
        let host = url.host?.lowercased() ?? ""
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let appNameParam = components?.queryItems?.first(where: { $0.name == "app" })?.value

        if host == "shield" {
            if let name = appNameParam, let matched = findManagedApp(matching: name) {
                let reason = blockReason(for: matched) ?? .sessionEnded
                presentShield(for: matched, reason: reason)
            } else if let active = activeSession,
                      let matched = managedApps.first(where: { $0.id == active.appID }) {
                presentShield(for: matched, reason: .sessionEnded)
            } else if let first = managedApps.first {
                presentShield(for: first, reason: .sessionEnded)
            }
        } else if host == "check", let name = appNameParam, let matched = findManagedApp(matching: name) {
            _ = startOrCheckSession(for: matched)
        }
    }

    // MARK: - App CRUD & Matching

    public func findManagedApp(matching name: String) -> ManagedApp? {
        let normalized = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let exact = managedApps.first(where: { $0.name.lowercased() == normalized }) {
            return exact
        }
        return managedApps.first(where: {
            $0.name.lowercased().contains(normalized) || normalized.contains($0.name.lowercased())
        })
    }

    public func upsertApp(_ app: ManagedApp) {
        var sanitized = app
        sanitized.dailyLimitMinutes = max(1, sanitized.dailyLimitMinutes)
        sanitized.sessionLimitMinutes = max(1, min(sanitized.sessionLimitMinutes, sanitized.dailyLimitMinutes))

        if let idx = managedApps.firstIndex(where: { $0.id == sanitized.id }) {
            managedApps[idx] = sanitized
        } else {
            managedApps.append(sanitized)
        }
        save()
    }

    public func deleteApp(id: UUID) {
        if activeSession?.appID == id {
            stopActiveSession(awardStarIfEligible: false)
        }
        managedApps.removeAll { $0.id == id }
        save()
    }

    public func toggleManualLock(for appID: UUID) {
        guard let idx = managedApps.firstIndex(where: { $0.id == appID }) else { return }
        managedApps[idx].isManuallyLocked.toggle()
        if managedApps[idx].isManuallyLocked && activeSession?.appID == appID {
            stopActiveSession(awardStarIfEligible: false)
        }
        save()
    }

    // MARK: - Star Rewards Management

    public func awardManualBonusStar(reason: String = "Bố mẹ khen thưởng bé ngoan") {
        starState.awardStars(1, reason: reason)
        recentStarCelebration = "+1 ⭐ cho \(settings.childName)!"
        save()
    }

    @discardableResult
    public func redeemReward(id: UUID) -> Bool {
        let success = starState.redeem(rewardID: id)
        if success { save() }
        return success
    }

    public func addReward(title: String, icon: String, starCost: Int) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        starState.rewards.append(FamilyReward(title: trimmed, icon: icon, starCost: starCost))
        save()
    }

    public func deleteReward(id: UUID) {
        starState.rewards.removeAll { $0.id == id }
        save()
    }

    // MARK: - Statistics (Daily & Weekly)

    public func last7DaysUsage(at date: Date = Date()) -> [DailyUsagePoint] {
        let keys = DateKeyFormatter.last7DateKeys(endingAt: date)
        let todayKey = DateKeyFormatter.key(for: date)

        return keys.map { key in
            var seconds = sessionLogs
                .filter { $0.dateKey == key }
                .reduce(0) { $0 + $1.durationSeconds }
            if key == todayKey, let active = activeSession, active.dateKey == todayKey {
                seconds += active.elapsedSeconds(at: date)
            }
            return DailyUsagePoint(
                dateKey: key,
                label: DateKeyFormatter.shortVietnameseWeekday(for: key),
                totalMinutes: Double(seconds) / 60.0,
                isToday: key == todayKey
            )
        }
    }

    public func appUsageBreakdown(last7Days: Bool, at date: Date = Date()) -> [AppUsageBreakdown] {
        let validKeys: Set<String>
        if last7Days {
            validKeys = Set(DateKeyFormatter.last7DateKeys(endingAt: date))
        } else {
            validKeys = [DateKeyFormatter.key(for: date)]
        }

        let todayKey = DateKeyFormatter.key(for: date)
        return managedApps.map { app in
            var seconds = sessionLogs
                .filter { $0.appID == app.id && validKeys.contains($0.dateKey) }
                .reduce(0) { $0 + $1.durationSeconds }
            if let active = activeSession,
               active.appID == app.id,
               validKeys.contains(active.dateKey),
               active.dateKey == todayKey {
                seconds += active.elapsedSeconds(at: date)
            }
            return AppUsageBreakdown(
                appID: app.id,
                appName: app.name,
                symbolName: app.symbolName,
                colorHex: app.colorHex,
                minutes: Double(seconds) / 60.0,
                dailyLimitMinutes: app.dailyLimitMinutes
            )
        }
        .sorted { $0.minutes > $1.minutes }
    }

    public func weeklyTotalMinutes(at date: Date = Date()) -> Int {
        let total = last7DaysUsage(at: date).reduce(0.0) { $0 + $1.totalMinutes }
        return Int(round(total))
    }

    // MARK: - Formatting Helpers

    public static func formatDuration(seconds: Int) -> String {
        let safe = max(0, seconds)
        let hours = safe / 3600
        let minutes = (safe % 3600) / 60
        let secs = safe % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%02d:%02d", minutes, secs)
    }

    public static func formatMinutesText(seconds: Int) -> String {
        let safe = max(0, seconds)
        let mins = safe / 60
        if mins >= 60 {
            let h = mins / 60
            let m = mins % 60
            return m == 0 ? "\(h) giờ" : "\(h)g \(m)p"
        }
        if mins == 0 && safe > 0 {
            return "< 1 phút"
        }
        return "\(mins) phút"
    }
}
