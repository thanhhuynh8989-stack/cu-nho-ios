import Foundation
import UserNotifications
import AVFoundation

@MainActor
public final class GentleNotificationService: NSObject, ObservableObject {
    public static let shared = GentleNotificationService()

    @Published public private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined
    private var audioPlayer: AVAudioPlayer?

    private enum NotificationID {
        static let fiveMinute = "cunho.reminder.5min"
        static let oneMinute = "cunho.reminder.1min"
        static let timeUp = "cunho.reminder.timeup"
        static let all = [fiveMinute, oneMinute, timeUp]
    }

    private override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
        Task { await refreshAuthorizationStatus() }
    }

    public func refreshAuthorizationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }

    @discardableResult
    public func requestAuthorization() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(
                options: [.alert, .sound, .badge]
            )
            await refreshAuthorizationStatus()
            registerCategories()
            return granted
        } catch {
            return false
        }
    }

    public func registerCategories() {
        let openShieldAction = UNNotificationAction(
            identifier: "OPEN_SHIELD_ACTION",
            title: "Mở Cú Nhỏ & Nhận ⭐",
            options: [.foreground]
        )
        let category = UNNotificationCategory(
            identifier: "CUNHO_GENTLE_ALERT",
            actions: [openShieldAction],
            intentIdentifiers: [],
            options: []
        )
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    public func scheduleSessionReminders(
        for session: ActiveSession,
        settings: AppSettings,
        customAppMessage: String
    ) {
        cancelSessionReminders()

        let remaining = session.remainingSeconds()
        guard remaining > 1 else { return }

        let center = UNUserNotificationCenter.current()
        let child = settings.childName.isEmpty ? "Bé yêu" : settings.childName

        // 1. Nhắc nhẹ trước 5 phút
        if settings.enableFiveMinuteWarning && remaining > 305 {
            let fireIn = TimeInterval(remaining - 300)
            let content = UNMutableNotificationContent()
            content.title = "Cú Nhỏ nhắc nhẹ 🌙"
            content.body = "\(child) ơi, còn 5 phút nữa cho \(session.appName) thôi nhé. Mình chuẩn bị xem nốt đoạn này nào!"
            content.categoryIdentifier = "CUNHO_GENTLE_ALERT"
            content.interruptionLevel = .timeSensitive
            if settings.enableGentleSound {
                content.sound = notificationSound(for: settings.selectedChime)
            }
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: fireIn, repeats: false)
            center.add(UNNotificationRequest(identifier: NotificationID.fiveMinute, content: content, trigger: trigger))
        }

        // 2. Nhắc ấm áp trước 1 phút
        if settings.enableOneMinuteWarning && remaining > 65 {
            let fireIn = TimeInterval(remaining - 60)
            let content = UNMutableNotificationContent()
            content.title = "Còn 1 phút cuối cùng ⭐"
            content.body = "\(child) chuẩn bị chào tạm biệt \(session.appName) nhé! Tắt đúng giờ để Cú Nhỏ tặng 1 ngôi sao lấp lánh nào."
            content.categoryIdentifier = "CUNHO_GENTLE_ALERT"
            content.interruptionLevel = .timeSensitive
            if settings.enableGentleSound {
                content.sound = notificationSound(for: .kalimba)
            }
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: fireIn, repeats: false)
            center.add(UNNotificationRequest(identifier: NotificationID.oneMinute, content: content, trigger: trigger))
        }

        // 3. Thông báo hết giờ nhẹ nhàng
        let endContent = UNMutableNotificationContent()
        endContent.title = settings.shieldTitle
        let messageBody = customAppMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Đã hết giờ dùng \(session.appName) rồi. \(child) cất máy nghỉ mắt và bấm vào đây nhận ⭐ nhé!"
            : customAppMessage
        endContent.body = messageBody
        endContent.categoryIdentifier = "CUNHO_GENTLE_ALERT"
        endContent.interruptionLevel = .timeSensitive
        endContent.userInfo = [
            "action": "showShield",
            "appID": session.appID.uuidString
        ]
        if settings.enableGentleSound {
            endContent.sound = notificationSound(for: .lullaby)
        }
        let endTrigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(remaining), repeats: false)
        center.add(UNNotificationRequest(identifier: NotificationID.timeUp, content: endContent, trigger: endTrigger))
    }

    public func cancelSessionReminders() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: NotificationID.all)
    }

    public func playPreviewChime(_ option: GentleChimeOption) {
        guard let url = Bundle.main.url(forResource: option.rawValue, withExtension: "wav") else {
            return
        }
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            audioPlayer?.stop()
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.volume = 0.85
            audioPlayer?.play()
        } catch {
            // Silently ignore preview failure on simulator/restricted audio states
        }
    }

    private func notificationSound(for option: GentleChimeOption) -> UNNotificationSound {
        if Bundle.main.url(forResource: option.rawValue, withExtension: "wav") != nil {
            return UNNotificationSound(named: UNNotificationSoundName(rawValue: option.fileNameWithExtension))
        }
        return .default
    }
}

extension GentleNotificationService: UNUserNotificationCenterDelegate {
    nonisolated public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        return [.banner, .sound, .list]
    }

    nonisolated public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let userInfo = response.notification.request.content.userInfo
        if let appIDStr = userInfo["appID"] as? String,
           let appID = UUID(uuidString: appIDStr) {
            await MainActor.run {
                TimeManager.shared.presentShieldForApp(id: appID, reason: .sessionEnded)
            }
        }
    }
}
