import Foundation
import AppIntents

// MARK: - ManagedApp Entity for Apple Shortcuts Picker

public struct ManagedAppEntity: AppEntity, Identifiable {
    public static var typeDisplayRepresentation: TypeDisplayRepresentation = "Ứng dụng của bé"
    public static var defaultQuery = ManagedAppEntityQuery()

    public var id: UUID
    public var name: String
    public var symbolName: String

    public var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(name)",
            subtitle: "Quản lý bởi Cú Nhỏ",
            image: .init(systemName: symbolName)
        )
    }

    public init(id: UUID, name: String, symbolName: String) {
        self.id = id
        self.name = name
        self.symbolName = symbolName
    }
}

public struct ManagedAppEntityQuery: EntityQuery {
    public init() {}

    public func entities(for identifiers: [UUID]) async throws -> [ManagedAppEntity] {
        let state = AppStoreStorage.shared.load()
        return state.managedApps
            .filter { identifiers.contains($0.id) }
            .map { ManagedAppEntity(id: $0.id, name: $0.name, symbolName: $0.symbolName) }
    }

    public func suggestedEntities() async throws -> [ManagedAppEntity] {
        let state = AppStoreStorage.shared.load()
        return state.managedApps.map {
            ManagedAppEntity(id: $0.id, name: $0.name, symbolName: $0.symbolName)
        }
    }

    public func defaultResult() async -> ManagedAppEntity? {
        let state = AppStoreStorage.shared.load()
        guard let first = state.managedApps.first else { return nil }
        return ManagedAppEntity(id: first.id, name: first.name, symbolName: first.symbolName)
    }
}

// MARK: - Intent 1: Chạy khi bé MỞ ứng dụng (Tự động hóa Phím tắt)

public struct CheckAndStartKidAppIntent: AppIntent {
    public static var title: LocalizedStringResource = "Kiểm tra & Bắt đầu giờ bé dùng"
    public static var description = IntentDescription(
        "Dùng trong Tự động hóa 'Khi mở ứng dụng'. Trả về Có (True) nếu ứng dụng đã hết giờ và cần khóa, hoặc Không (False) nếu bé vẫn được dùng."
    )
    public static var openAppWhenRun: Bool = false

    @Parameter(title: "Ứng dụng")
    public var app: ManagedAppEntity?

    public init() {}

    public init(app: ManagedAppEntity?) {
        self.app = app
    }

    @MainActor
    public func perform() async throws -> some IntentResult & ReturnsValue<Bool> & ProvidesDialog {
        let manager = TimeManager.shared
        manager.reloadFromStorage()

        let resolvedApp: ManagedApp?
        if let chosen = app {
            resolvedApp = manager.managedApps.first(where: { $0.id == chosen.id })
                ?? manager.findManagedApp(matching: chosen.name)
        } else {
            resolvedApp = manager.managedApps.first
        }

        guard let managed = resolvedApp else {
            return .result(value: false, dialog: "Chưa tìm thấy ứng dụng trong danh sách Cú Nhỏ.")
        }

        let outcome = manager.startOrCheckSession(for: managed)
        switch outcome {
        case .blocked(let reason):
            return .result(
                value: true,
                dialog: "\(managed.name) đã \(reason.badgeText.lowercased()). Hãy mở màn hình nghỉ mắt cho bé."
            )
        case .alreadyRunning(let remainingSeconds):
            let mins = max(1, remainingSeconds / 60)
            return .result(
                value: false,
                dialog: "Đang tiếp tục phiên \(managed.name), còn khoảng \(mins) phút."
            )
        case .started(let allocatedSeconds, _):
            let mins = max(1, allocatedSeconds / 60)
            return .result(
                value: false,
                dialog: "Bắt đầu phiên \(managed.name) trong \(mins) phút. Cú Nhỏ sẽ nhắc nhẹ bé trước khi hết giờ."
            )
        }
    }
}

// MARK: - Intent 2: Mở ngay Màn hình Khóa Dịu Nhẹ của Cú Nhỏ

public struct OpenGentleShieldIntent: AppIntent {
    public static var title: LocalizedStringResource = "Mở màn hình khóa dịu nhẹ Cú Nhỏ"
    public static var description = IntentDescription(
        "Chuyển ngay sang màn hình nghỉ mắt thân thiện của Cú Nhỏ khi ứng dụng của bé đã hết giờ."
    )
    public static var openAppWhenRun: Bool = true

    @Parameter(title: "Ứng dụng")
    public var app: ManagedAppEntity?

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        let manager = TimeManager.shared
        manager.reloadFromStorage()
        if let selected = app,
           let managed = manager.managedApps.first(where: { $0.id == selected.id }) {
            let reason = manager.blockReason(for: managed) ?? .sessionEnded
            manager.presentShield(for: managed, reason: reason)
        } else if let active = manager.activeSession,
                  let managed = manager.managedApps.first(where: { $0.id == active.appID }) {
            manager.presentShield(for: managed, reason: .sessionEnded)
        } else if let first = manager.managedApps.first {
            manager.presentShield(for: first, reason: .dailyLimitReached)
        }
        return .result()
    }
}

// MARK: - Intent 3: Chạy khi bé ĐÓNG ứng dụng (Tự lưu giờ + tặng sao nếu tắt đúng lúc)

public struct EndKidAppSessionIntent: AppIntent {
    public static var title: LocalizedStringResource = "Kết thúc phiên dùng của bé"
    public static var description = IntentDescription(
        "Dùng trong Tự động hóa 'Khi đóng ứng dụng' để dừng bộ đếm, lưu chính xác thời gian đã dùng và tự tặng ⭐ nếu bé tắt đúng giờ."
    )
    public static var openAppWhenRun: Bool = false

    @Parameter(title: "Ứng dụng")
    public var app: ManagedAppEntity?

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let manager = TimeManager.shared
        manager.reloadFromStorage()

        guard let active = manager.activeSession else {
            return .result(dialog: "Không có phiên nào đang chạy.")
        }

        if let targetApp = app, targetApp.id != active.appID {
            return .result(dialog: "Phiên hiện tại thuộc về \(active.appName).")
        }

        let appName = active.appName
        let nearEnd = active.remainingSeconds() <= 90 || active.isExpired()
        manager.stopActiveSession(awardStarIfEligible: nearEnd)
        if nearEnd {
            return .result(dialog: "Bé đã tắt \(appName) đúng giờ! Cú Nhỏ đã lưu thời gian và tặng ⭐.")
        } else {
            return .result(dialog: "Đã dừng bộ đếm cho \(appName) và cộng dồn vào thời gian hôm nay.")
        }
    }
}

// MARK: - App Shortcuts Provider

public struct CuNhoShortcutsProvider: AppShortcutsProvider {
    public static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: CheckAndStartKidAppIntent(),
            phrases: [
                "Kiểm tra giờ bé dùng trong \(.applicationName)",
                "Bắt đầu giờ xem của bé với \(.applicationName)"
            ],
            shortTitle: "Kiểm tra giờ bé dùng",
            systemImageName: "hourglass.circle.fill"
        )
        AppShortcut(
            intent: EndKidAppSessionIntent(),
            phrases: [
                "Kết thúc phiên dùng của bé trong \(.applicationName)"
            ],
            shortTitle: "Kết thúc phiên dùng",
            systemImageName: "checkmark.circle.fill"
        )
        AppShortcut(
            intent: OpenGentleShieldIntent(),
            phrases: [
                "Mở màn hình nghỉ mắt \(.applicationName)"
            ],
            shortTitle: "Màn hình nghỉ mắt",
            systemImageName: "moon.stars.fill"
        )
    }
}
