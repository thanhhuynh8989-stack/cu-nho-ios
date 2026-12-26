import SwiftUI

public struct OnboardingView: View {
    @ObservedObject private var timeManager = TimeManager.shared

    @State private var step: Int = 0
    @State private var childName: String = ""
    @State private var selectedMode: DeviceManagementMode = .sharedWithParent
    @State private var pinInput: String = ""
    @State private var confirmPinInput: String = ""
    @State private var pinError: String?

    public init() {}

    public var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "#F4F5FF"), Color(hex: "#FFF7F0")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 20) {
                // Thanh tiến trình 3 bước
                HStack(spacing: 8) {
                    ForEach(0..<3, id: \.self) { idx in
                        Capsule()
                            .fill(idx <= step ? AppTheme.parentAccent : Color.secondary.opacity(0.2))
                            .frame(height: 5)
                    }
                }
                .padding(.horizontal, 28)
                .padding(.top, 16)

                TabView(selection: $step) {
                    stepWelcomeView.tag(0)
                    stepDeviceModeView.tag(1)
                    stepPinAndPermissionView.tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut(duration: 0.25), value: step)

                // Nút điều hướng đáy
                HStack(spacing: 12) {
                    if step > 0 {
                        Button {
                            withAnimation { step -= 1 }
                        } label: {
                            Text("Quay lại")
                                .font(.headline)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: 110)
                                .padding(.vertical, 16)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(Color.white.opacity(0.8))
                                )
                        }
                    }

                    Button {
                        handleNextAction()
                    } label: {
                        Text(step == 2 ? "Bắt đầu dùng Cú Nhỏ" : "Tiếp tục")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(AppTheme.parentAccent)
                            )
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 22)
            }
        }
    }

    private var stepWelcomeView: some View {
        ScrollView {
            VStack(spacing: 22) {
                Spacer(minLength: 12)
                OwlMascotView(mood: .happy, size: 145)

                VStack(spacing: 8) {
                    Text("Chào mừng đến với Cú Nhỏ")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(AppTheme.kidTextPrimary)
                    Text("Giúp bé tạo thói quen dùng thiết bị lành mạnh bằng những lời nhắc dịu nhẹ và sao thưởng mỗi ngày.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Tên gọi thân mật của bé")
                        .font(.subheadline.weight(.semibold))
                    TextField("Ví dụ: Sóc, Bống, Minh Khôi...", text: $childName)
                        .textFieldStyle(.plain)
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.white)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(AppTheme.parentAccent.opacity(0.25), lineWidth: 1)
                        )
                    Text("Cú Nhỏ sẽ dùng tên này trong các lời nhắc nhẹ nhàng cho bé.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(18)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.white.opacity(0.85))
                )
                .padding(.horizontal, 24)
            }
        }
    }

    private var stepDeviceModeView: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 8) {
                    Text("Chọn chế độ thiết bị")
                        .font(.title2.weight(.bold))
                    Text("Bạn có thể chuyển đổi linh hoạt giữa hai chế độ bất cứ lúc nào trong Cài đặt.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                }
                .padding(.top, 12)

                VStack(spacing: 14) {
                    ForEach(DeviceManagementMode.allCases) { mode in
                        Button {
                            selectedMode = mode
                        } label: {
                            HStack(alignment: .top, spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(selectedMode == mode ? AppTheme.parentAccent : AppTheme.parentAccentSoft)
                                        .frame(width: 48, height: 48)
                                    Image(systemName: mode.iconName)
                                        .font(.title3)
                                        .foregroundStyle(selectedMode == mode ? .white : AppTheme.parentAccent)
                                }

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(mode.title)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Text(mode.subtitle)
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                        .multilineTextAlignment(.leading)
                                }

                                Spacer()

                                Image(systemName: selectedMode == mode ? "checkmark.circle.fill" : "circle")
                                    .font(.title3)
                                    .foregroundStyle(selectedMode == mode ? AppTheme.parentAccent : .secondary.opacity(0.4))
                            }
                            .padding(16)
                            .background(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .fill(Color.white)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .strokeBorder(
                                        selectedMode == mode ? AppTheme.parentAccent : Color.clear,
                                        lineWidth: 2
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 24)
            }
        }
    }

    private var stepPinAndPermissionView: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(AppTheme.parentAccentSoft)
                            .frame(width: 64, height: 64)
                        Image(systemName: "key.fill")
                            .font(.title2)
                            .foregroundStyle(AppTheme.parentAccent)
                    }
                    Text("Tạo mã PIN Phụ huynh")
                        .font(.title2.weight(.bold))
                    Text("Dùng 4 chữ số để bảo vệ cài đặt và duyệt khi bé xin thêm thời gian.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                }
                .padding(.top, 8)

                VStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Mã PIN 4 số")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        SecureField("Nhập 4 chữ số (mặc định: 1234)", text: $pinInput)
                            .keyboardType(.numberPad)
                            .padding(14)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color(uiColor: .secondarySystemGroupedBackground)))
                            .onChange(of: pinInput) { _, newValue in
                                pinInput = String(newValue.filter(\.isNumber).prefix(4))
                                pinError = nil
                            }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Nhập lại mã PIN")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        SecureField("Xác nhận 4 chữ số", text: $confirmPinInput)
                            .keyboardType(.numberPad)
                            .padding(14)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color(uiColor: .secondarySystemGroupedBackground)))
                            .onChange(of: confirmPinInput) { _, newValue in
                                confirmPinInput = String(newValue.filter(\.isNumber).prefix(4))
                                pinError = nil
                            }
                    }

                    if let pinError {
                        Text(pinError)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(AppTheme.softCoral)
                    }
                }
                .padding(18)
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.white))
                .padding(.horizontal, 24)

                HStack(spacing: 12) {
                    Image(systemName: "bell.badge.fill")
                        .font(.title3)
                        .foregroundStyle(AppTheme.gentleAmber)
                    Text("Ở bước hoàn tất, hãy chọn **Cho phép Thông báo** để Cú Nhỏ rung chuông nhẹ nhắc bé trước 5 phút & 1 phút.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.85)))
                .padding(.horizontal, 24)
            }
        }
    }

    private func handleNextAction() {
        if step < 2 {
            withAnimation { step += 1 }
            return
        }

        let trimmedPin = pinInput.isEmpty ? "1234" : pinInput
        if !pinInput.isEmpty {
            guard pinInput.count == 4 else {
                pinError = "Mã PIN cần đủ 4 chữ số."
                return
            }
            guard pinInput == confirmPinInput else {
                pinError = "Hai lần nhập mã PIN chưa khớp."
                return
            }
        }

        let cleanName = childName.trimmingCharacters(in: .whitespacesAndNewlines)
        timeManager.settings.childName = cleanName.isEmpty ? "Bé Yêu" : cleanName
        timeManager.settings.deviceMode = selectedMode
        timeManager.settings.parentPinHash = AppSettings.hashPin(trimmedPin)
        timeManager.settings.hasCompletedOnboarding = true
        timeManager.save()

        Task {
            _ = await GentleNotificationService.shared.requestAuthorization()
        }
    }
}
