import Foundation

public struct PersistedAppState: Codable, Equatable {
    public var managedApps: [ManagedApp]
    public var settings: AppSettings
    public var sessionLogs: [UsageSessionLog]
    public var activeSession: ActiveSession?
    public var starState: StarProgressState

    public init(
        managedApps: [ManagedApp] = ManagedApp.defaultStarterApps,
        settings: AppSettings = AppSettings(),
        sessionLogs: [UsageSessionLog] = [],
        activeSession: ActiveSession? = nil,
        starState: StarProgressState = StarProgressState()
    ) {
        self.managedApps = managedApps
        self.settings = settings
        self.sessionLogs = sessionLogs
        self.activeSession = activeSession
        self.starState = starState
    }
}

/// Lưu trữ cục bộ an toàn: ưu tiên App Group nếu có (khi cài kèm Widget Extension),
/// tự động dự phòng về UserDefaults.standard nếu cài bản NoExtensions qua SideStore/AltStore.
public final class AppStoreStorage {
    public static let shared = AppStoreStorage()

    public static let appGroupIdentifier = "group.com.cunho.kidtime"
    private let stateKey = "cunho.persisted.state.v1"

    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }()

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    private var defaults: UserDefaults {
        if let groupDefaults = UserDefaults(suiteName: Self.appGroupIdentifier) {
            return groupDefaults
        }
        return .standard
    }

    private init() {}

    public func load() -> PersistedAppState {
        if let data = defaults.data(forKey: stateKey),
           let decoded = try? decoder.decode(PersistedAppState.self, from: data) {
            return decoded
        }
        // Fallback check standard defaults in case App Group status changed after reinstall
        if let data = UserDefaults.standard.data(forKey: stateKey),
           let decoded = try? decoder.decode(PersistedAppState.self, from: data) {
            return decoded
        }
        return PersistedAppState()
    }

    public func save(_ state: PersistedAppState) {
        guard let data = try? encoder.encode(state) else { return }
        defaults.set(data, forKey: stateKey)
        if defaults !== UserDefaults.standard {
            UserDefaults.standard.set(data, forKey: stateKey)
        }
    }
}
