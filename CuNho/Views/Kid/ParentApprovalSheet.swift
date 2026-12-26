import SwiftUI

public enum ParentApprovalPurpose {
    case unlockParentAction(title: String, subtitle: String)
    case approveExtraTime(app: ManagedApp)
}

public struct ParentApprovalSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var timeManager = TimeManager.shared

    public let purpose: ParentApprovalPurpose
    public let onUnlocked: (() -> Void)?

    @State private var enteredPin: String = ""
    @State private var isAuthenticated: Bool = false
    @State private var errorMessage: String?
    @State private var shakeOffset: CGFloat = 0

    // Extra time options after authentication
    @State private var selectedExtraMinutes: Int = 5
    @State private var extendDailyCap: Bool = true

    public init(purpose: ParentApprovalPurpose, onUnlocked: (() -> Void)? = nil) {
        self.purpose = purpose
        self.onUnlocked = onUnlocked
    }

    public var body: some View {
        NavigationStack {
            Group {
                if isAuthenticated, case .approveExtraTime(let app) = purpose {
                    extraTimeApprovalView(for: app)
                } else {
                    pinEntryView
                }
            }
            .navigationTitle(isAuthenticated ? "Duyệt thêm thời gian" : "Xác nhận phụ huynh")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đóng") { dismiss() }
                }
            }
            .task {
                if timeManager.settings.useBiometrics && ParentAuthService.shared.canUseBiometrics {
                    await attemptBiometricAuth()
                }
            }
        }
    }

    private var pinEntryView: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 10)

            VStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(AppTheme.parentAccentSoft)
                        .frame(width: 64, height: 64)
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(AppTheme.parentAccent)
                }

                Text(headerTitle)
                    .font(.title3.weight(.bold))
                Text(headerSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }

            // 4 chấm PIN
            HStack(spacing: 18) {
                ForEach(0..<4, id: \.self) { index in
                    Circle()
                        .fill(index < enteredPin.count ? AppTheme.parentAccent : Color.secondary.opacity(0.22))
                        .frame(width: 16, height: 16)
                        .scaleEffect(index < enteredPin.count ? 1.15 : 1.0)
                        .animation(.spring(response: 0.25), value: enteredPin.count)
                }
            }
            .offset(x: shakeOffset)

            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.softCoral)
            } else {
                Text(" ")
                    .font(.footnote)
            }

            // Bàn phím số gọn gàng
            VStack(spacing: 14) {
                ForEach([[1, 2, 3], [4, 5, 6], [7, 8, 9]], id: \.self) { row in
                    HStack(spacing: 22) {
                        ForEach(row, id: \.self) { digit in
                            keypadButton(label: "\(digit)") {
                                appendDigit("\(digit)")
                            }
                        }
                    }
                }

                HStack(spacing: 22) {
                    if timeManager.settings.useBiometrics && ParentAuthService.shared.canUseBiometrics {
                        Button {
                            Task { await attemptBiometricAuth() }
                        } label: {
                            Image(systemName: ParentAuthService.shared.biometricIconName)
                                .font(.title2)
                                .foregroundStyle(AppTheme.parentAccent)
                                .frame(width: 72, height: 72)
                                .background(Circle().fill(AppTheme.parentAccentSoft))
                        }
                    } else {
                        Color.clear.frame(width: 72, height: 72)
                    }

                    keypadButton(label: "0") {
                        appendDigit("0")
                    }

                    Button {
                        if !enteredPin.isEmpty {
                            enteredPin.removeLast()
                            errorMessage = nil
                        }
                    } label: {
                        Image(systemName: "delete.left.fill")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                            .frame(width: 72, height: 72)
                    }
                }
            }

            Spacer()
        }
        .padding(.horizontal)
    }

    private func extraTimeApprovalView(for app: ManagedApp) -> some View {
        let remainingDailyMin = timeManager.remainingDailySeconds(for: app) / 60

        return ScrollView {
            VStack(spacing: 20) {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color(hex: app.colorHex).opacity(0.16))
                            .frame(width: 52, height: 52)
                        Image(systemName: app.symbolName)
                            .font(.title2)
                            .foregroundStyle(Color(hex: app.colorHex))
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(app.name)
                            .font(.headline)
                        Text("Hạn mức ngày còn lại: \(remainingDailyMin) phút")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .parentCard()

                VStack(alignment: .leading, spacing: 12) {
                    Text("Chọn thời gian cho bé thêm")
                        .font(.subheadline.weight(.semibold))

                    HStack(spacing: 10) {
                        ForEach([5, 10, 15, 20], id: \.self) { mins in
                            Button {
                                selectedExtraMinutes = mins
                            } label: {
                                Text("+\(mins)p")
                                    .font(.headline.monospacedDigit())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .fill(selectedExtraMinutes == mins ? AppTheme.parentAccent : AppTheme.parentAccentSoft)
                                    )
                                    .foregroundStyle(selectedExtraMinutes == mins ? .white : AppTheme.parentAccent)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .parentCard()

                VStack(alignment: .leading, spacing: 10) {
                    Toggle(isOn: $extendDailyCap) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Cho phép vượt hạn mức ngày hôm nay")
                                .font(.subheadline.weight(.medium))
                            Text(extendDailyCap
                                 ? "Cấp trọn \(selectedExtraMinutes) phút ngay cả khi bé đã dùng hết hạn mức ngày."
                                 : "Chỉ cấp tối đa trong phần còn lại của hạn mức ngày (\(remainingDailyMin) phút).")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(AppTheme.parentAccent)
                }
                .parentCard()

                Button {
                    timeManager.grantExtraTime(
                        minutes: selectedExtraMinutes,
                        for: app,
                        extendDailyLimit: extendDailyCap
                    )
                    dismiss()
                } label: {
                    Text("Đồng ý cho bé thêm \(selectedExtraMinutes) phút")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(AppTheme.parentAccent)
                        )
                        .foregroundStyle(.white)
                }
                .disabled(!extendDailyCap && remainingDailyMin <= 0)
                .opacity((!extendDailyCap && remainingDailyMin <= 0) ? 0.5 : 1.0)
            }
            .padding()
        }
        .background(Color(uiColor: .systemGroupedBackground))
    }

    private func keypadButton(label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.title2.weight(.semibold).monospacedDigit())
                .foregroundStyle(.primary)
                .frame(width: 72, height: 72)
                .background(
                    Circle()
                        .fill(Color(uiColor: .secondarySystemFill))
                )
        }
        .buttonStyle(.plain)
    }

    private var headerTitle: String {
        switch purpose {
        case .unlockParentAction(let title, _): return title
        case .approveExtraTime: return "Bố mẹ xác nhận"
        }
    }

    private var headerSubtitle: String {
        switch purpose {
        case .unlockParentAction(_, let subtitle): return subtitle
        case .approveExtraTime(let app):
            return "Nhập mã PIN phụ huynh hoặc \(ParentAuthService.shared.biometricDisplayName) để duyệt thêm giờ cho \(app.name)."
        }
    }

    private func appendDigit(_ digit: String) {
        guard enteredPin.count < 4 else { return }
        enteredPin.append(digit)
        errorMessage = nil

        if enteredPin.count == 4 {
            if timeManager.settings.verifyPin(enteredPin) {
                handleAuthSuccess()
            } else {
                errorMessage = "Mã PIN chưa đúng, vui lòng thử lại."
                triggerShake()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    enteredPin = ""
                }
            }
        }
    }

    private func attemptBiometricAuth() async {
        let ok = await ParentAuthService.shared.authenticateWithBiometrics(reason: headerSubtitle)
        if ok {
            handleAuthSuccess()
        }
    }

    private func handleAuthSuccess() {
        switch purpose {
        case .unlockParentAction:
            onUnlocked?()
            dismiss()
        case .approveExtraTime:
            withAnimation(.spring(response: 0.35)) {
                isAuthenticated = true
            }
        }
    }

    private func triggerShake() {
        withAnimation(.default) { shakeOffset = -10 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            withAnimation(.default) { shakeOffset = 10 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            withAnimation(.default) { shakeOffset = 0 }
        }
    }
}
