import SwiftUI
import Charts

public struct ReportsAndStarsView: View {
    @ObservedObject private var timeManager = TimeManager.shared

    @State private var selectedTab: Int = 0 // 0 = Thống kê, 1 = Sao thưởng
    @State private var showWeeklyBreakdown: Bool = false
    @State private var showAddRewardSheet: Bool = false
    @State private var newRewardTitle: String = ""
    @State private var newRewardCost: Int = 5
    @State private var pendingAuthAction: (() -> Void)?
    @State private var showParentAuth: Bool = false
    @State private var redeemedBanner: String?

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    Picker("Chế độ xem", selection: $selectedTab) {
                        Text("Thống kê").tag(0)
                        Text("Sao thưởng ⭐").tag(1)
                    }
                    .pickerStyle(.segmented)

                    if selectedTab == 0 {
                        statisticsSection
                    } else {
                        starRewardsSection
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(selectedTab == 0 ? "Thống kê" : "Sao thưởng")
            .sheet(isPresented: $showAddRewardSheet) {
                addRewardSheet
            }
            .sheet(isPresented: $showParentAuth) {
                ParentApprovalSheet(
                    purpose: .unlockParentAction(
                        title: "Xác nhận phụ huynh",
                        subtitle: "Xác nhận để thưởng sao hoặc đổi phần quà cho bé."
                    ),
                    onUnlocked: {
                        let action = pendingAuthAction
                        pendingAuthAction = nil
                        action?()
                    }
                )
            }
        }
    }

    // MARK: - Thống kê Ngày / Tuần (Swift Charts)

    private var statisticsSection: some View {
        let weekPoints = timeManager.last7DaysUsage(at: timeManager.now)
        let todayMin = Int(round(Double(timeManager.totalUsedSecondsToday(at: timeManager.now)) / 60.0))
        let weekTotal = timeManager.weeklyTotalMinutes(at: timeManager.now)
        let avgPerDay = Int(round(Double(weekTotal) / 7.0))
        let breakdown = timeManager.appUsageBreakdown(last7Days: showWeeklyBreakdown, at: timeManager.now)

        return VStack(spacing: 16) {
            // 3 chỉ số nhanh
            HStack(spacing: 10) {
                kpiTile(title: "Hôm nay", value: "\(todayMin)p", icon: "clock.fill", color: AppTheme.parentAccent)
                kpiTile(title: "7 ngày qua", value: "\(weekTotal)p", icon: "calendar", color: AppTheme.calmMint)
                kpiTile(title: "TB / ngày", value: "\(avgPerDay)p", icon: "chart.line.uptrend.xyaxis", color: AppTheme.gentleAmber)
            }

            // Biểu đồ cột 7 ngày
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Thời lượng 7 ngày gần nhất")
                        .font(.headline)
                    Spacer()
                    Text("Đơn vị: phút")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Chart {
                    ForEach(weekPoints) { point in
                        BarMark(
                            x: .value("Ngày", point.label),
                            y: .value("Phút", point.totalMinutes)
                        )
                        .cornerRadius(7)
                        .foregroundStyle(
                            point.isToday
                                ? AppTheme.parentAccent
                                : AppTheme.parentAccent.opacity(0.38)
                        )
                    }

                    if timeManager.settings.globalDailyCapEnabled {
                        RuleMark(y: .value("Hạn mức ngày", Double(timeManager.settings.globalDailyCapMinutes)))
                            .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                            .foregroundStyle(AppTheme.softCoral.opacity(0.8))
                            .annotation(position: .top, alignment: .trailing) {
                                Text("Mức ngày \(timeManager.settings.globalDailyCapMinutes)p")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(AppTheme.softCoral)
                            }
                    }
                }
                .frame(height: 190)
                .chartYAxis {
                    AxisMarks(position: .leading)
                }
            }
            .parentCard()

            // Phân bổ theo từng ứng dụng
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Chi tiết theo ứng dụng")
                        .font(.headline)
                    Spacer()
                    Picker("Kỳ", selection: $showWeeklyBreakdown) {
                        Text("Hôm nay").tag(false)
                        Text("Tuần này").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 170)
                }

                if breakdown.isEmpty || breakdown.allSatisfy({ $0.minutes < 0.1 }) {
                    Text("Chưa có dữ liệu sử dụng trong khoảng thời gian này.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 18)
                } else {
                    let maxMinutes = max(1.0, breakdown.map(\.minutes).max() ?? 1.0)
                    ForEach(breakdown) { item in
                        VStack(spacing: 6) {
                            HStack {
                                Image(systemName: item.symbolName)
                                    .foregroundStyle(Color(hex: item.colorHex))
                                    .frame(width: 22)
                                Text(item.appName)
                                    .font(.subheadline.weight(.semibold))
                                Spacer()
                                Text("\(Int(round(item.minutes))) phút")
                                    .font(.subheadline.weight(.bold).monospacedDigit())
                                    .foregroundStyle(.primary)
                            }
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color(uiColor: .tertiarySystemFill))
                                    Capsule()
                                        .fill(Color(hex: item.colorHex))
                                        .frame(width: max(6, geo.size.width * min(1.0, item.minutes / maxMinutes)))
                                }
                            }
                            .frame(height: 8)
                        }
                    }
                }
            }
            .parentCard()
        }
    }

    private func kpiTile(title: String, value: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(color)
            Text(value)
                .font(.title3.weight(.bold).monospacedDigit())
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .parentCard(padding: 12)
    }

    // MARK: - Sao Thưởng & Quà Gia Đình (Pastel Positive Reinforcement)

    private var starRewardsSection: some View {
        VStack(spacing: 16) {
            // Hũ Sao Thưởng pastel dễ thương
            VStack(spacing: 14) {
                HStack(spacing: 14) {
                    OwlMascotView(mood: .celebrating, size: 84)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Hũ sao của \(timeManager.settings.childName)")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.kidTextSecondary)
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("\(timeManager.starState.balance)")
                                .font(.system(size: 40, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(AppTheme.kidTextPrimary)
                            Image(systemName: "star.fill")
                                .font(.title2)
                                .foregroundStyle(AppTheme.starGold)
                        }
                        HStack(spacing: 10) {
                            Label("Chuỗi \(timeManager.starState.currentStreakDays) ngày", systemImage: "flame.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Color(hex: "#D97706"))
                            Text("• Tổng \(timeManager.starState.lifetimeEarned) ⭐")
                                .font(.caption)
                                .foregroundStyle(AppTheme.kidTextSecondary)
                        }
                    }
                    Spacer()
                }

                Button {
                    runProtected {
                        timeManager.awardManualBonusStar()
                    }
                } label: {
                    Label("Tặng thêm +1 ⭐ khen bé ngoan", systemImage: "star.circle.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(AppTheme.kidTextPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white.opacity(0.82)))
                }
            }
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "#FEF3C7"), Color(hex: "#FDE68A").opacity(0.75), Color(hex: "#FBCFE8").opacity(0.55)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )

            if let redeemedBanner {
                HStack {
                    Image(systemName: "gift.fill")
                        .foregroundStyle(AppTheme.calmMint)
                    Text(redeemedBanner)
                        .font(.footnote.weight(.semibold))
                    Spacer()
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.calmMint.opacity(0.14)))
            }

            // Danh sách phần quà gia đình
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Đổi sao lấy quà gia đình")
                        .font(.headline)
                    Spacer()
                    Button {
                        runProtected {
                            showAddRewardSheet = true
                        }
                    } label: {
                        Label("Thêm quà", systemImage: "plus.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.parentAccent)
                    }
                }

                ForEach(timeManager.starState.rewards) { reward in
                    let canAfford = timeManager.starState.balance >= reward.starCost
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(AppTheme.kidGoldLight)
                                .frame(width: 44, height: 44)
                            Image(systemName: reward.icon)
                                .font(.title3)
                                .foregroundStyle(AppTheme.starGold)
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            Text(reward.title)
                                .font(.subheadline.weight(.semibold))
                            Text("\(reward.starCost) ⭐\(reward.timesRedeemed > 0 ? " • Đã đổi \(reward.timesRedeemed) lần" : "")")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Button {
                            runProtected {
                                if timeManager.redeemReward(id: reward.id) {
                                    redeemedBanner = "Chúc mừng \(timeManager.settings.childName) đã đổi quà: \(reward.title)!"
                                }
                            }
                        } label: {
                            Text("Đổi")
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Capsule().fill(canAfford ? AppTheme.calmMint : Color.secondary.opacity(0.2)))
                                .foregroundStyle(canAfford ? .white : .secondary)
                        }
                        .disabled(!canAfford)
                    }
                    .padding(.vertical, 4)
                }
            }
            .parentCard()

            // Lịch sử sao gần đây
            if !timeManager.starState.transactions.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Nhật ký sao gần đây")
                        .font(.headline)

                    ForEach(timeManager.starState.transactions.prefix(8)) { tx in
                        HStack {
                            Text(tx.delta > 0 ? "+\(tx.delta) ⭐" : "\(tx.delta) ⭐")
                                .font(.subheadline.weight(.bold).monospacedDigit())
                                .foregroundStyle(tx.delta > 0 ? AppTheme.starGold : AppTheme.parentAccent)
                                .frame(width: 56, alignment: .leading)
                            Text(tx.reason)
                                .font(.footnote)
                                .foregroundStyle(.primary)
                            Spacer()
                            Text(tx.date, style: .time)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .parentCard()
            }
        }
    }

    private var addRewardSheet: some View {
        NavigationStack {
            Form {
                Section("Phần quà mới cho bé") {
                    TextField("VD: Đi ăn kem cùng bố mẹ", text: $newRewardTitle)
                    Stepper("Số sao cần đổi: \(newRewardCost) ⭐", value: $newRewardCost, in: 1...50)
                }
            }
            .navigationTitle("Thêm quà thưởng")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { showAddRewardSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Thêm") {
                        timeManager.addReward(title: newRewardTitle, icon: "gift.fill", starCost: newRewardCost)
                        newRewardTitle = ""
                        newRewardCost = 5
                        showAddRewardSheet = false
                    }
                    .disabled(newRewardTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func runProtected(_ action: @escaping () -> Void) {
        if timeManager.settings.deviceMode == .childOwnDevice || timeManager.settings.requireAuthForSettings {
            pendingAuthAction = action
            showParentAuth = true
        } else {
            action()
        }
    }
}
