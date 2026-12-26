import Foundation
import CryptoKit

public enum DeviceManagementMode: String, Codable, CaseIterable, Identifiable {
    case sharedWithParent
    case childOwnDevice

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .sharedWithParent: return "Dùng chung máy với bố mẹ"
        case .childOwnDevice: return "Máy riêng của bé"
        }
    }

    public var subtitle: String {
        switch self {
        case .sharedWithParent:
            return "Bố mẹ bật nhanh phiên cho bé trước khi đưa máy. Mọi thay đổi và mở khóa cần Face ID / mã PIN."
        case .childOwnDevice:
            return "Tự động kiểm soát khi bé mở ứng dụng qua Phím tắt iOS. Luôn yêu cầu mã PIN phụ huynh để chỉnh sửa."
        }
    }

    public var iconName: String {
        switch self {
        case .sharedWithParent: return "person.2.fill"
        case .childOwnDevice: return "ipad.and.iphone"
        }
    }
}

public enum GentleChimeOption: String, Codable, CaseIterable, Identifiable {
    case windchime = "gentle_windchime"
    case kalimba = "gentle_kalimba"
    case lullaby = "gentle_lullaby"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .windchime: return "Chuông gió dịu nhẹ"
        case .kalimba: return "Đàn Kalimba ấm áp"
        case .lullaby: return "Hộp nhạc ru ngủ"
        }
    }

    public var fileNameWithExtension: String {
        "\(rawValue).wav"
    }

    public var iconName: String {
        switch self {
        case .windchime: return "wind"
        case .kalimba: return "music.note"
        case .lullaby: return "moon.stars.fill"
        }
    }
}

public struct AppSettings: Codable, Equatable {
    public var hasCompletedOnboarding: Bool
    public var childName: String
    public var deviceMode: DeviceManagementMode
    public var parentPinHash: String
    public var useBiometrics: Bool
    public var requireAuthForSettings: Bool

    /// Hạn mức tổng tất cả ứng dụng mỗi ngày (tuỳ chọn, giúp tổng ngày toàn máy không vượt mức)
    public var globalDailyCapEnabled: Bool
    public var globalDailyCapMinutes: Int

    /// Nhắc nhở nhẹ nhàng
    public var enableFiveMinuteWarning: Bool
    public var enableOneMinuteWarning: Bool
    public var enableGentleSound: Bool
    public var selectedChime: GentleChimeOption

    /// Nội dung màn hình khóa thân thiện cho bé
    public var shieldTitle: String
    public var shieldSubtitle: String

    /// Tự thưởng sao khi bé dừng đúng giờ
    public var autoAwardStarOnTime: Bool

    public init(
        hasCompletedOnboarding: Bool = false,
        childName: String = "Bé Yêu",
        deviceMode: DeviceManagementMode = .sharedWithParent,
        parentPinHash: String = AppSettings.hashPin("1234"),
        useBiometrics: Bool = true,
        requireAuthForSettings: Bool = true,
        globalDailyCapEnabled: Bool = true,
        globalDailyCapMinutes: Int = 90,
        enableFiveMinuteWarning: Bool = true,
        enableOneMinuteWarning: Bool = true,
        enableGentleSound: Bool = true,
        selectedChime: GentleChimeOption = .windchime,
        shieldTitle: String = "Mắt nghỉ ngơi thôi nào!",
        shieldSubtitle: String = "Bé đã xem rất ngoan hôm nay. Hãy tắt ứng dụng để nhận thêm 1 ngôi sao lấp lánh nhé!",
        autoAwardStarOnTime: Bool = true
    ) {
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.childName = childName
        self.deviceMode = deviceMode
        self.parentPinHash = parentPinHash
        self.useBiometrics = useBiometrics
        self.requireAuthForSettings = requireAuthForSettings
        self.globalDailyCapEnabled = globalDailyCapEnabled
        self.globalDailyCapMinutes = max(10, globalDailyCapMinutes)
        self.enableFiveMinuteWarning = enableFiveMinuteWarning
        self.enableOneMinuteWarning = enableOneMinuteWarning
        self.enableGentleSound = enableGentleSound
        self.selectedChime = selectedChime
        self.shieldTitle = shieldTitle
        self.shieldSubtitle = shieldSubtitle
        self.autoAwardStarOnTime = autoAwardStarOnTime
    }

    public static func hashPin(_ pin: String) -> String {
        let salted = "CuNho.ParentPin.v1::\(pin)"
        let digest = SHA256.hash(data: Data(salted.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    public func verifyPin(_ pin: String) -> Bool {
        AppSettings.hashPin(pin) == parentPinHash
    }
}
