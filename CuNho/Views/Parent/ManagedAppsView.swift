import SwiftUI

public struct ManagedAppsView: View {
    @ObservedObject private var timeManager = TimeManager.shared

    @State private var editingApp: ManagedApp?
    @State private var showAddNewSheet = false
    @State private var pendingParentAuthAction: (() -> Void)?
    @State private var showParentAuth = false

    public init() {}

    public var body: some View {
        NavigationStack {
            List {
                // Thông báo nguyên tắc hạn mức phiên <= hạn mức ngày
                Section {
                    HStack(spacing: 12) {
                        Image(systemName: "checkmark.shield.fill")
                            .font(.title2)
                            .foregroundStyle(AppTheme.calmMint)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Quy tắc thông minh: Phiên ≤ Ngày")
                                .font(.subheadline.weight(.semibold))
                            Text("Tổng thời lượng các phiên trong ngày sẽ tự động co lại để không bao giờ vượt quá hạn mức mỗi ngày bạn đặt.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Danh sách ứng dụng (\(timeManager.managedApps.count))") {
                    if timeManager.managedApps.isEmpty {
                        Text("Bấm nút + ở góc trên để thêm YouTube Kids, Roblox hoặc ứng dụng bé hay dùng.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 8)
                    } else {
                        ForEach(timeManager.managedApps) { app in
                            Button {
                                runProtected {
                                    editingApp = app
                                }
                            } label: {
                                appRow(app)
                            }
                            .buttonStyle(.plain)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    runProtected {
                                        timeManager.deleteApp(id: app.id)
                                    }
                                } label: {
                                    Label("Xóa", systemImage: "trash")
                                }
                            }
                        }
                    }
                }

                Section("Thêm nhanh ứng dụng phổ biến") {
                    let existingNames = Set(timeManager.managedApps.map { $0.name.lowercased() })
                    let availablePresets = ManagedApp.presets.filter { !existingNames.contains($0.name.lowercased()) }

                    if availablePresets.isEmpty {
                        Text("Bạn đã thêm tất cả ứng dụng gợi ý.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(availablePresets) { preset in
                                    Button {
                                        runProtected {
                                            let newApp = ManagedApp(
                                                name: preset.name,
                                                symbolName: preset.symbolName,
                                                colorHex: preset.colorHex,
                                                dailyLimitMinutes: preset.defaultDailyMinutes,
                                                sessionLimitMinutes: preset.defaultSessionMinutes
                                            )
                                            timeManager.upsertApp(newApp)
                                        }
                                    } label: {
                                        HStack(spacing: 8) {
                                            Image(systemName: preset.symbolName)
                                                .foregroundStyle(Color(hex: preset.colorHex))
                                            Text(preset.name)
                                                .font(.subheadline.weight(.medium))
                                                .foregroundStyle(.primary)
                                            Image(systemName: "plus.circle.fill")
                                                .font(.caption)
                                                .foregroundStyle(AppTheme.parentAccent)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 9)
                                        .background(
                                            Capsule().fill(Color(uiColor: .secondarySystemGroupedBackground))
                                        )
                                        .overlay(
                                            Capsule().strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.75)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .listRowInsets(EdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12))
                        .listRowBackground(Color.clear)
                    }
                }
            }
            .navigationTitle("Ứng dụng")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        runProtected {
                            showAddNewSheet = true
                        }
                    } label: {
                        Label("Thêm", systemImage: "plus")
                    }
                }
            }
            .sheet(item: $editingApp) { app in
                AppEditorSheet(existingApp: app)
            }
            .sheet(isPresented: $showAddNewSheet) {
                AppEditorSheet(existingApp: nil)
            }
            .sheet(isPresented: $showParentAuth) {
                ParentApprovalSheet(
                    purpose: .unlockParentAction(
                        title: "Mở khóa chỉnh sửa",
                        subtitle: "Xác nhận phụ huynh để thêm hoặc thay đổi giới hạn ứng dụng."
                    ),
                    onUnlocked: {
                        let action = pendingParentAuthAction
                        pendingParentAuthAction = nil
                        action?()
                    }
                )
            }
        }
    }

    private func appRow(_ app: ManagedApp) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(hex: app.colorHex).opacity(0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: app.symbolName)
                    .font(.title3)
                    .foregroundStyle(Color(hex: app.colorHex))
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(app.name)
                        .font(.headline)
                    if !app.isEnabled {
                        Text("Tạm tắt")
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Color.secondary.opacity(0.15)))
                            .foregroundStyle(.secondary)
                    }
                }
                Text(app.budgetSummaryText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
    }

    private func runProtected(_ action: @escaping () -> Void) {
        if timeManager.settings.deviceMode == .childOwnDevice || timeManager.settings.requireAuthForSettings {
            pendingParentAuthAction = action
            showParentAuth = true
        } else {
            action()
        }
    }
}
