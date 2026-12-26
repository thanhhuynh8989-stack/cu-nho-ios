import SwiftUI

public struct DashboardView: View {
    @ObservedObject private var timeManager = TimeManager.shared

    @State private var showKidTimer = false
    @State private var showShortcutsGuide = false
    @State private var showAddAppSheet = false

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    // Header tóm tắt chế độ & sao thưởng
                    topStatusRow

                    // Thẻ phiên đang chạy (nếu có)
                    if let active = timeManager.activeSession {
                        activeSessionHeroCard(active)
                    }

                    // Thẻ tổng quan hôm nay
                    todaySummaryCard

                    // Danh sách ứng dụng quản lý nhanh
                    managedAppsSection

                    // Banner hướng dẫn Tự động hóa Phím tắt
                    shortcutsCalloutCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Cú Nhỏ")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddAppSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(AppTheme.parentAccent)
                    }
                }
            }
            .sheet(isPresented: $showKidTimer) {
                KidActiveTimerSheet()
            }
            .sheet(isPresented: $showShortcutsGuide) {
                ShortcutsSetupGuideView()
            }
            .sheet(isPresented: $showAddAppSheet) {
                AppEditorSheet(existingApp: nil)
            }
        }
    }

    private var topStatusRow: some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: timeManager.settings.deviceMode.iconName)
                    .font(.caption.weight(.semibold))
                Text(timeManager.settings.deviceMode == .sharedWithParent ? "Dùng chung máy" : "Máy riêng của bé")
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(AppTheme.parentAccent)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Capsule().fill(AppTheme.parentAccentSoft))

            Spacer()

            HStack(spacing: 5) {
                Image(systemName: "star.fill")
                    .font(.caption)
                    .foregroundStyle(AppTheme.starGold)
                Text("\(timeManager.starState.balance) sao")
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(.primary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Capsule().fill(AppTheme.kidGoldLight))
        }
    }

    private func activeSessionHeroCard(_ session: ActiveSession) -> some View {
        let remaining = session.remainingSeconds(at: timeManager.now)
        let progress = session.progress(at: timeManager.now)
        let phaseColor: Color = remaining <= 60 ? AppTheme.softCoral : (remaining <= 300 ? AppTheme.gentleAmber : AppTheme.calmMint)
        let app = timeManager.managedApps.first(where: { $0.id == session.appID })
        let dailyRemaining = app.map { timeManager.remainingDailySeconds(for: $0, at: timeManager.now) } ?? remaining

        return VStack(spacing: 16) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .stroke(phaseColor.opacity(0.18), lineWidth: 6)
                        .frame(width: 58, height: 58)
                    Circle()
                        .trim(from: 0, to: max(0.03, 1.0 - progress))
                        .stroke(phaseColor, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 58, height: 58)
                    Image(systemName: session.symbolName)
                        .font(.title3)
                        .foregroundStyle(Color(hex: session.colorHex))
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(phaseColor)
                            .frame(width: 8, height: 8)
                        Text("ĐANG TRONG PHIÊN")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(phaseColor)
                    }
                    Text(session.appName)
                        .font(.headline)
                    Text("Hôm nay còn: \(TimeManager.formatMinutesText(seconds: dailyRemaining))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(TimeManager.formatDuration(seconds: remaining))
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(phaseColor)
                    Text("còn lại phiên")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 10) {
                Button {
                    showKidTimer = true
                } label: {
                    Label("Màn hình của bé", systemImage: "sparkles")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AppTheme.parentAccentSoft))
                        .foregroundStyle(AppTheme.parentAccent)
                }

                Button {
                    timeManager.stopActiveSession(awardStarIfEligible: true)
                } label: {
                    Label("Dừng & Lưu", systemImage: "stop.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(uiColor: .tertiarySystemFill)))
                        .foregroundStyle(.primary)
                }
            }
        }
        .parentCard()
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(phaseColor.opacity(0.35), lineWidth: 1.2)
        )
    }

    private var todaySummaryCard: some View {
        let totalUsedSec = timeManager.totalUsedSecondsToday(at: timeManager.now)
        let capEnabled = timeManager.settings.globalDailyCapEnabled
        let capSec = timeManager.settings.globalDailyCapMinutes * 60
        let ratio = capEnabled && capSec > 0 ? min(1.0, Double(totalUsedSec) / Double(capSec)) : 0
        let todayCount = timeManager.sessionLogs.filter { $0.dateKey == DateKeyFormatter.key(for: timeManager.now) }.count + (timeManager.activeSession == nil ? 0 : 1)

        return HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Hôm nay của \(timeManager.settings.childName)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                Text(TimeManager.formatMinutesText(seconds: totalUsedSec))
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .monospacedDigit()

                if capEnabled {
                    Text("Tổng hạn mức ngày: \(timeManager.settings.globalDailyCapMinutes) phút • \(todayCount) phiên")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("\(todayCount) phiên đã dùng hôm nay • Chuỗi ngoan \(timeManager.starState.currentStreakDays) ngày")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            ZStack {
                Circle()
                    .stroke(AppTheme.parentAccent.opacity(0.14), lineWidth: 9)
                Circle()
                    .trim(from: 0, to: capEnabled ? max(0.03, ratio) : 0.25)
                    .stroke(
                        ratio >= 0.9 ? AppTheme.softCoral : AppTheme.parentAccent,
                        style: StrokeStyle(lineWidth: 9, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 0) {
                    Text(capEnabled ? "\(Int(round(ratio * 100)))%" : "\(todayCount)")
                        .font(.subheadline.weight(.bold).monospacedDigit())
                    Text(capEnabled ? "ngày" : "phiên")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 68, height: 68)
        }
        .parentCard()
    }

    private var managedAppsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Ứng dụng đang quản lý")
                    .font(.headline)
                Spacer()
                Text("\(timeManager.managedApps.count) ứng dụng")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 4)

            if timeManager.managedApps.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "apps.iphone.badge.plus")
                        .font(.largeTitle)
                        .foregroundStyle(AppTheme.parentAccent.opacity(0.7))
                    Text("Chưa có ứng dụng nào trong danh sách")
                        .font(.subheadline.weight(.semibold))
                    Button("Thêm ứng dụng đầu tiên") {
                        showAddAppSheet = true
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppTheme.parentAccent)
                }
                .frame(maxWidth: .infinity)
                .parentCard(padding: 24)
            } else {
                ForEach(timeManager.managedApps) { app in
                    dashboardAppRow(app)
                }
            }
        }
    }

    private func dashboardAppRow(_ app: ManagedApp) -> some View {
        let todayKey = DateKeyFormatter.key(for: timeManager.now)
        let usedSec = timeManager.usedSecondsToday(for: app.id, at: timeManager.now)
        let dailyLimitSec = app.effectiveDailyLimitMinutes(for: todayKey) * 60
        let ratio = dailyLimitSec > 0 ? min(1.0, Double(usedSec) / Double(dailyLimitSec)) : 1.0
        let nextSessionSec = timeManager.nextSessionAllocationSeconds(for: app, at: timeManager.now)
        let isRunningThis = timeManager.activeSession?.appID == app.id
        let isBlocked = timeManager.blockReason(for: app, at: timeManager.now) != nil

        return VStack(spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color(hex: app.colorHex).opacity(0.14))
                        .frame(width: 46, height: 46)
                    Image(systemName: app.symbolName)
                        .font(.title3)
                        .foregroundStyle(Color(hex: app.colorHex))
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(app.name)
                            .font(.headline)
                        if app.isManuallyLocked {
                            Image(systemName: "lock.fill")
                                .font(.caption2)
                                .foregroundStyle(AppTheme.softCoral)
                        }
                    }
                    Text("Phiên \(app.clampedSessionLimitMinutes)p • Ngày \(app.effectiveDailyLimitMinutes(for: todayKey))p")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                // Nút khóa nhanh
                Button {
                    timeManager.toggleManualLock(for: app.id)
                } label: {
                    Image(systemName: app.isManuallyLocked ? "lock.fill" : "lock.open")
                        .font(.subheadline)
                        .foregroundStyle(app.isManuallyLocked ? AppTheme.softCoral : .secondary)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color(uiColor: .tertiarySystemFill)))
                }
                .buttonStyle(.plain)

                // Nút bắt đầu phiên hoặc mở khóa dịu nhẹ
                Button {
                    if isRunningThis {
                        showKidTimer = true
                    } else {
                        let result = timeManager.startOrCheckSession(for: app)
                        if case .started = result, timeManager.settings.deviceMode == .sharedWithParent {
                            showKidTimer = true
                        }
                    }
                } label: {
                    Text(isRunningThis ? "Đang chạy" : (isBlocked ? "Hết giờ" : "Bắt đầu"))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            Capsule().fill(
                                isRunningThis ? AppTheme.calmMint : (isBlocked ? AppTheme.softCoral : AppTheme.parentAccent)
                            )
                        )
                }
                .buttonStyle(.plain)
            }

            // Thanh tiến trình hạn mức ngày + thông tin phiên tiếp theo
            VStack(spacing: 6) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color(uiColor: .tertiarySystemFill))
                        Capsule()
                            .fill(ratio >= 1.0 ? AppTheme.softCoral : Color(hex: app.colorHex))
                            .frame(width: max(6, geo.size.width * ratio))
                    }
                }
                .frame(height: 7)

                HStack {
                    Text("Đã dùng: \(TimeManager.formatMinutesText(seconds: usedSec)) / \(app.effectiveDailyLimitMinutes(for: todayKey)) phút")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                    if nextSessionSec > 0 {
                        Text("Phiên kế tiếp: tối đa \(TimeManager.formatMinutesText(seconds: nextSessionSec))")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(AppTheme.parentAccent)
                    } else {
                        Text("Đã khóa nghỉ ngơi")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(AppTheme.softCoral)
                    }
                }
            }
        }
        .parentCard(padding: 14)
    }

    private var shortcutsCalloutCard: some View {
        Button {
            showShortcutsGuide = true
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(LinearGradient(colors: [Color(hex: "#6366F1"), Color(hex: "#EC4899")], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 44, height: 44)
                    Image(systemName: "wand.and.stars")
                        .font(.title3)
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Tự động khóa khi bé mở ứng dụng")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.primary)
                    Text("Kết nối Phím tắt iOS trong 60 giây — miễn phí hoàn toàn, không cần tài khoản Apple trả phí.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .parentCard(padding: 14)
        }
        .buttonStyle(.plain)
    }
}
