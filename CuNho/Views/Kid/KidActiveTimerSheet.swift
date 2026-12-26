import SwiftUI

/// Màn hình đếm ngược pastel vui vẻ dành cho bé xem khi đang trong phiên.
public struct KidActiveTimerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var timeManager = TimeManager.shared

    public init() {}

    public var body: some View {
        ZStack {
            AppTheme.kidCalmTimerGradient
                .ignoresSafeArea()

            if let session = timeManager.activeSession {
                let remaining = session.remainingSeconds(at: timeManager.now)
                let progress = session.progress(at: timeManager.now)
                let mood: OwlMood = remaining <= 60 ? .sleepy : (remaining <= 300 ? .gentleWarning : .happy)
                let ringColor: Color = remaining <= 60 ? AppTheme.softCoral : (remaining <= 300 ? AppTheme.gentleAmber : AppTheme.calmMint)

                VStack(spacing: 24) {
                    HStack {
                        HStack(spacing: 8) {
                            Image(systemName: session.symbolName)
                                .foregroundStyle(Color(hex: session.colorHex))
                            Text(session.appName)
                                .font(.headline.weight(.bold))
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color.white.opacity(0.8)))

                        Spacer()

                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title2)
                                .foregroundStyle(AppTheme.kidTextSecondary.opacity(0.6))
                        }
                    }
                    .padding(.horizontal)

                    Spacer()

                    OwlMascotView(mood: mood, size: 132)

                    // Vòng tròn đếm ngược pastel
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.75), lineWidth: 16)
                        Circle()
                            .trim(from: 0, to: max(0.02, 1.0 - progress))
                            .stroke(
                                ringColor,
                                style: StrokeStyle(lineWidth: 16, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .animation(.linear(duration: 0.5), value: progress)

                        VStack(spacing: 6) {
                            Text(TimeManager.formatDuration(seconds: remaining))
                                .font(.system(size: 46, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(AppTheme.kidTextPrimary)
                            Text(statusCaption(remaining: remaining))
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundStyle(AppTheme.kidTextSecondary)
                        }
                    }
                    .frame(width: 220, height: 220)

                    Text(friendlyEncouragement(remaining: remaining))
                        .font(.system(size: 16, weight: .medium, design: .rounded))
                        .foregroundStyle(AppTheme.kidTextPrimary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)

                    Spacer()

                    Button {
                        timeManager.stopActiveSession(awardStarIfEligible: true)
                        dismiss()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "star.fill")
                                .foregroundStyle(Color(hex: "#FEF08A"))
                            Text("Con dừng sớm & Nghỉ mắt nhé!")
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            LinearGradient(
                                colors: [AppTheme.kidMintStart, AppTheme.kidMintEnd],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                        )
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 20)
                }
                .padding(.top, 16)
            } else {
                VStack(spacing: 16) {
                    OwlMascotView(mood: .happy, size: 120)
                    Text("Hiện chưa có phiên nào đang chạy")
                        .font(.headline)
                    Button("Đóng") { dismiss() }
                        .buttonStyle(.borderedProminent)
                }
            }
        }
    }

    private func statusCaption(remaining: Int) -> String {
        if remaining <= 60 { return "Sắp hết giờ rồi 🌙" }
        if remaining <= 300 { return "Còn dưới 5 phút" }
        return "Thời gian còn lại"
    }

    private func friendlyEncouragement(remaining: Int) -> String {
        let child = timeManager.settings.childName.isEmpty ? "Bé" : timeManager.settings.childName
        if remaining <= 60 {
            return "\(child) chuẩn bị chào tạm biệt ứng dụng nhé! Tắt đúng giờ sẽ nhận 1 ⭐ lấp lánh đó."
        } else if remaining <= 300 {
            return "Còn vài phút nữa thôi, \(child) xem nốt đoạn này thật vui rồi nghỉ mắt nhé!"
        } else {
            return "Chúc \(child) xem thật ngoan! Cú Nhỏ sẽ rung chuông êm dịu khi sắp hết giờ."
        }
    }
}
