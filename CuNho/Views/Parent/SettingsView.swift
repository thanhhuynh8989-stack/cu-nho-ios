import SwiftUI

public struct SettingsView: View {
    @ObservedObject private var timeManager = TimeManager.shared
    @ObservedObject private var notifService = GentleNotificationService.shared

    @State private var isUnlockedForSession = false
    @State private var showParentAuth = false
    @State private var showShortcutsGuide = false
    @State private var showChangePinSheet = false

    @State private var newPin = ""
    @State private var confirmPin = ""
    @State private var pinFeedback: String?

    public init() {}

    public var body: some View {
        NavigationStack {
            Group {
                if needsParentUnlock {
                    lockedSettingsPlaceholder
                } else {
                    settingsForm
                }
            }
            .navigationTitle("Cài đặt")
            .sheet(isPresented: $showParentAuth) {
                ParentApprovalSheet(
                    purpose: .unlockParentAction(
                        title: "Mở khóa Cài đặt",
                        subtitle: "Khu vực này dành riêng cho phụ huynh."
                    ),
                    onUnlocked: {
                        isUnlockedForSession = true
                    }
                )
            }
            .sheet(isPresented: $showShortcutsGuide) {
                ShortcutsSetupGuideView()
            }
            .sheet(isPresented: $showChangePinSheet) {
                changePinSheet
            }
        }
    }

    private var needsParentUnlock: Bool {
        (timeManager.settings.requireAuthForSettings || timeManager.settings.deviceMode == .childOwnDevice)
            && !isUnlockedForSession
    }

    private var lockedSettingsPlaceholder: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(AppTheme.parentAccentSoft)
                    .frame(width: 82, height: 82)
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(AppTheme.parentAccent)
            }
            Text("Góc cài đặt Phụ huynh")
                .font(.title3.weight(.bold))
            Text("Xác nhận bằng \(ParentAuthService.shared.biometricDisplayName) hoặc mã PIN 4 số để điều chỉnh hạn mức và thông báo.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)

            Button {
                showParentAuth = true
            } label: {
                Label("Mở khóa Phụ huynh", systemImage: ParentAuthService.shared.biometricIconName)
                    .font(.headline)
                    .padding(.horizontal, 26)
                    .padding(.vertical, 14)
                    .background(Capsule().fill(AppTheme.parentAccent))
                    .foregroundStyle(.white)
            }
            .padding(.top, 6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(uiColor: .systemGroupedBackground))
    }

    private var settingsForm: some View {
        Form {
            Section("Hồ sơ & Chế độ thiết bị") {
                HStack {
                    Text("Tên của bé")
                    Spacer()
                    TextField("Tên bé", text: Binding(
                        get: { timeManager.settings.childName },
                        set: { timeManager.settings.childName = $0; timeManager.save() }
                    ))
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(AppTheme.parentAccent)
                }

                Picker("Chế độ quản lý", selection: Binding(
                    get: { timeManager.settings.deviceMode },
                    set: { timeManager.settings.deviceMode = $0; timeManager.save() }
                )) {
                    ForEach(DeviceManagementMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
            }

            Section {
                Toggle("Giới hạn tổng thời gian mỗi ngày", isOn: Binding(
                    get: { timeManager.settings.globalDailyCapEnabled },
                    set: { timeManager.settings.globalDailyCapEnabled = $0; timeManager.save() }
                ))
                .tint(AppTheme.parentAccent)

                if timeManager.settings.globalDailyCapEnabled {
                    Stepper(
                        "Tổng tối đa: \(timeManager.settings.globalDailyCapMinutes) phút/ngày",
                        value: Binding(
                            get: { timeManager.settings.globalDailyCapMinutes },
                            set: { timeManager.settings.globalDailyCapMinutes = $0; timeManager.save() }
                        ),
                        in: 15...360,
                        step: 15
                    )
                }
            } header: {
                Text("Hạn mức tổng toàn máy")
            } footer: {
                Text("Khi bật, tổng thời gian tất cả các phiên và ứng dụng cộng lại trong ngày không vượt quá hạn mức này.")
            }

            Section("Nhắc nhở dịu nhẹ & Âm thanh") {
                Toggle("Nhắc nhẹ trước 5 phút", isOn: Binding(
                    get: { timeManager.settings.enableFiveMinuteWarning },
                    set: { timeManager.settings.enableFiveMinuteWarning = $0; timeManager.save() }
                ))
                .tint(AppTheme.parentAccent)

                Toggle("Nhắc ấm áp trước 1 phút", isOn: Binding(
                    get: { timeManager.settings.enableOneMinuteWarning },
                    set: { timeManager.settings.enableOneMinuteWarning = $0; timeManager.save() }
                ))
                .tint(AppTheme.parentAccent)

                Toggle("Phát chuông êm dịu khi nhắc", isOn: Binding(
                    get: { timeManager.settings.enableGentleSound },
                    set: { timeManager.settings.enableGentleSound = $0; timeManager.save() }
                ))
                .tint(AppTheme.parentAccent)

                if timeManager.settings.enableGentleSound {
                    ForEach(GentleChimeOption.allCases) { option in
                        HStack {
                            Button {
                                timeManager.settings.selectedChime = option
                                timeManager.save()
                                GentleNotificationService.shared.playPreviewChime(option)
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: option.iconName)
                                        .foregroundStyle(AppTheme.parentAccent)
                                        .frame(width: 24)
                                    Text(option.title)
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    if timeManager.settings.selectedChime == option {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(AppTheme.parentAccent)
                                    }
                                }
                            }
                            .buttonStyle(.plain)

                            Button {
                                GentleNotificationService.shared.playPreviewChime(option)
                            } label: {
                                Image(systemName: "speaker.wave.2.fill")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.parentAccent)
                                    .padding(7)
                                    .background(Circle().fill(AppTheme.parentAccentSoft))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if notifService.authorizationStatus != .authorized {
                    Button {
                        Task { _ = await GentleNotificationService.shared.requestAuthorization() }
                    } label: {
                        Label("Bật quyền Thông báo iOS", systemImage: "bell.badge.fill")
                            .foregroundStyle(AppTheme.gentleAmber)
                    }
                }
            }

            Section("Màn hình khóa dịu nhẹ & Sao thưởng") {
                TextField("Tiêu đề màn hình khóa", text: Binding(
                    get: { timeManager.settings.shieldTitle },
                    set: { timeManager.settings.shieldTitle = $0; timeManager.save() }
                ))
                TextField("Lời nhắn động viên cho bé", text: Binding(
                    get: { timeManager.settings.shieldSubtitle },
                    set: { timeManager.settings.shieldSubtitle = $0; timeManager.save() }
                ), axis: .vertical)
                .lineLimit(2...4)

                Toggle("Tự tặng +1 ⭐ khi bé dừng đúng giờ", isOn: Binding(
                    get: { timeManager.settings.autoAwardStarOnTime },
                    set: { timeManager.settings.autoAwardStarOnTime = $0; timeManager.save() }
                ))
                .tint(AppTheme.starGold)

                if let sampleApp = timeManager.managedApps.first {
                    Button {
                        timeManager.presentShield(for: sampleApp, reason: .sessionEnded)
                    } label: {
                        Label("Xem thử Màn hình Khóa Dịu Nhẹ", systemImage: "moon.stars.fill")
                            .foregroundStyle(AppTheme.parentAccent)
                    }
                }
            }

            Section("Tự động hóa & Bảo mật Phụ huynh") {
                Button {
                    showShortcutsGuide = true
                } label: {
                    Label("Hướng dẫn cài Tự động hóa Phím tắt iOS", systemImage: "wand.and.stars")
                }

                Toggle("Mở khóa bằng \(ParentAuthService.shared.biometricDisplayName)", isOn: Binding(
                    get: { timeManager.settings.useBiometrics },
                    set: { timeManager.settings.useBiometrics = $0; timeManager.save() }
                ))
                .tint(AppTheme.parentAccent)

                Toggle("Khóa mục Cài đặt & Sửa ứng dụng", isOn: Binding(
                    get: { timeManager.settings.requireAuthForSettings },
                    set: { timeManager.settings.requireAuthForSettings = $0; timeManager.save() }
                ))
                .tint(AppTheme.parentAccent)

                Button {
                    showChangePinSheet = true
                } label: {
                    Label("Đổi mã PIN Phụ huynh (4 số)", systemImage: "key.fill")
                }

                Button {
                    isUnlockedForSession = false
                } label: {
                    Label("Khóa lại góc Phụ huynh ngay", systemImage: "lock.fill")
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var changePinSheet: some View {
        NavigationStack {
            Form {
                Section("Đặt mã PIN 4 chữ số mới") {
                    SecureField("Mã PIN mới (4 số)", text: $newPin)
                        .keyboardType(.numberPad)
                        .onChange(of: newPin) { _, val in
                            newPin = String(val.filter(\.isNumber).prefix(4))
                            pinFeedback = nil
                        }
                    SecureField("Nhập lại mã PIN mới", text: $confirmPin)
                        .keyboardType(.numberPad)
                        .onChange(of: confirmPin) { _, val in
                            confirmPin = String(val.filter(\.isNumber).prefix(4))
                            pinFeedback = nil
                        }
                    if let pinFeedback {
                        Text(pinFeedback)
                            .font(.caption)
                            .foregroundStyle(AppTheme.softCoral)
                    }
                }
            }
            .navigationTitle("Đổi mã PIN")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { showChangePinSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        guard newPin.count == 4 else {
                            pinFeedback = "Mã PIN phải gồm đúng 4 chữ số."
                            return
                        }
                        guard newPin == confirmPin else {
                            pinFeedback = "Hai lần nhập PIN chưa khớp."
                            return
                        }
                        timeManager.settings.parentPinHash = AppSettings.hashPin(newPin)
                        timeManager.save()
                        newPin = ""
                        confirmPin = ""
                        showChangePinSheet = false
                    }
                }
            }
        }
    }
}
