import SwiftUI

/// Màn hình khóa dịu nhẹ màu pastel dành riêng cho bé khi hết giờ phiên hoặc hết hạn mức ngày.
public struct GentleShieldView: View {
    @ObservedObject private var timeManager = TimeManager.shared

    public let app: ManagedApp
    public let reason: ShieldReason

    @State private var showParentApproval = false
    @State private var showStarSparkle = false

    public init(app: ManagedApp, reason: ShieldReason) {
        self.app = app
        self.reason = reason
    }

    public var body: some View {
        ZStack {
            AppTheme.kidTwilightGradient
                .ignoresSafeArea()

            // Các ngôi sao nền lấp lánh nhẹ
            GeometryReader { geo in
                ForEach(0..<10, id: \.self) { idx in
                    Circle()
                        .fill(Color.white.opacity(idx.isMultiple(of: 2) ? 0.55 : 0.3))
                        .frame(width: CGFloat(4 + (idx % 4) * 2), height: CGFloat(4 + (idx % 4) * 2))
                        .position(
                            x: geo.size.width * CGFloat(((idx * 37 + 13) % 90) + 5) / 100.0,
                            y: geo.size.height * CGFloat(((idx * 23 + 7) % 45) + 4) / 100.0
                        )
                }
            }
            .ignoresSafeArea()

            VStack(spacing: 22) {
                Spacer(minLength: 16)

                // Nhãn ứng dụng & lý do nhẹ nhàng
                HStack(spacing: 8) {
                    Image(systemName: app.symbolName)
                        .foregroundStyle(Color(hex: app.colorHex))
                    Text(app.name)
                        .font(.subheadline.weight(.semibold))
                    Text("•")
                        .foregroundStyle(.secondary)
                    Text(reason.badgeText)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.kidTextSecondary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background(Capsule().fill(AppTheme.kidCardSurface))
                .foregroundStyle(AppTheme.kidTextPrimary)

                // Linh vật Cú Nhỏ buồn ngủ dễ thương
                OwlMascotView(mood: showStarSparkle ? .celebrating : .sleepy, size: 158)

                // Thẻ thông điệp dịu nhẹ cho bé
                VStack(spacing: 12) {
                    Text(timeManager.settings.shieldTitle)
                        .font(.system(size: 27, weight: .bold, design: .rounded))
                        .foregroundStyle(AppTheme.kidTextPrimary)
                        .multilineTextAlignment(.center)

                    Text(resolvedMessage)
                        .font(.system(size: 16, weight: .medium, design: .rounded))
                        .foregroundStyle(AppTheme.kidTextSecondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)

                    Divider()
                        .padding(.vertical, 4)

                    HStack(spacing: 8) {
                        Image(systemName: remainingDailyMinutes > 0 ? "clock.badge.checkmark" : "moon.zzz.fill")
                            .foregroundStyle(AppTheme.parentAccent)
                        Text(remainingHintText)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(AppTheme.kidTextPrimary)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.white.opacity(0.65))
                    )
                }
                .padding(22)
                .background(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(AppTheme.kidCardSurface)
                        .shadow(color: Color(hex: "#7C6FB5").opacity(0.16), radius: 18, x: 0, y: 8)
                )
                .padding(.horizontal, 22)

                Spacer()

                // Hai nút hành động êm dịu
                VStack(spacing: 12) {
                    Button {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                            showStarSparkle = true
                        }
                        if timeManager.settings.enableGentleSound {
                            GentleNotificationService.shared.playPreviewChime(.windchime)
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
                            timeManager.childAcceptedGentleLock()
                        }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: canEarnStarRightNow ? "star.fill" : "checkmark.circle.fill")
                                .font(.title3)
                                .foregroundStyle(Color(hex: "#FEF08A"))
                            Text(canEarnStarRightNow ? "Con tắt ngay & Nhận ⭐" : "Con hiểu rồi, nghỉ mắt thôi!")
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(
                            LinearGradient(
                                colors: [AppTheme.kidMintStart, AppTheme.kidMintEnd],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
                        )
                        .shadow(color: AppTheme.calmMint.opacity(0.35), radius: 10, x: 0, y: 5)
                    }

                    Button {
                        showParentApproval = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "lock.fill")
                                .font(.caption)
                            Text("Xin bố mẹ thêm thời gian")
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                        }
                        .foregroundStyle(AppTheme.kidTextPrimary.opacity(0.85))
                        .padding(.vertical, 12)
                        .padding(.horizontal, 20)
                        .background(
                            Capsule()
                                .fill(Color.white.opacity(0.55))
                        )
                    }
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 26)
            }
        }
        .sheet(isPresented: $showParentApproval) {
            ParentApprovalSheet(purpose: .approveExtraTime(app: app))
        }
    }

    private var remainingDailyMinutes: Int {
        timeManager.remainingDailySeconds(for: app) / 60
    }

    private var canEarnStarRightNow: Bool {
        timeManager.activeSession != nil && timeManager.settings.autoAwardStarOnTime
    }

    private var resolvedMessage: String {
        let custom = app.customGentleMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        if !custom.isEmpty { return custom }
        let name = timeManager.settings.childName.isEmpty ? "Bé" : timeManager.settings.childName
        return "\(name) ơi, \(timeManager.settings.shieldSubtitle)"
    }

    private var remainingHintText: String {
        switch reason {
        case .manuallyLocked:
            return "Bố mẹ đang bật giờ nghỉ ngơi cho \(app.name)."
        case .globalDailyCapReached:
            return "Hôm nay con đã dùng đủ tổng thời gian rồi, hẹn ngày mai nhé!"
        case .dailyLimitReached:
            return "Hôm nay \(app.name) đã đủ giờ rồi, hẹn ngày mai gặp lại nhé!"
        case .sessionEnded:
            if remainingDailyMinutes > 0 {
                return "Mắt nghỉ xíu nhé! Hôm nay \(app.name) vẫn còn \(remainingDailyMinutes) phút."
            } else {
                return "Hôm nay con đã xem đủ giờ rồi, giỏi lắm!"
            }
        }
    }
}
