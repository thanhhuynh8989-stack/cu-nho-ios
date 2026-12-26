import SwiftUI

public struct AppEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var timeManager = TimeManager.shared

    private let existingApp: ManagedApp?

    @State private var name: String
    @State private var symbolName: String
    @State private var colorHex: String
    @State private var dailyLimitMinutes: Int
    @State private var sessionLimitMinutes: Int
    @State private var isEnabled: Bool
    @State private var customGentleMessage: String

    private let iconChoices = [
        "play.tv.fill", "play.rectangle.fill", "gamecontroller.fill",
        "cube.fill", "music.note.tv.fill", "safari.fill",
        "film.fill", "book.fill", "paintbrush.fill", "sparkles.tv.fill"
    ]

    private let colorChoices = [
        "#EF4444", "#6366F1", "#10B981", "#F59E0B",
        "#EC4899", "#3B82F6", "#8B5CF6", "#14B8A6"
    ]

    public init(existingApp: ManagedApp?) {
        self.existingApp = existingApp
        _name = State(initialValue: existingApp?.name ?? "")
        _symbolName = State(initialValue: existingApp?.symbolName ?? "play.tv.fill")
        _colorHex = State(initialValue: existingApp?.colorHex ?? "#6366F1")
        _dailyLimitMinutes = State(initialValue: existingApp?.dailyLimitMinutes ?? 45)
        _sessionLimitMinutes = State(initialValue: existingApp?.clampedSessionLimitMinutes ?? 15)
        _isEnabled = State(initialValue: existingApp?.isEnabled ?? true)
        _customGentleMessage = State(initialValue: existingApp?.customGentleMessage ?? "")
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section("Thông tin ứng dụng") {
                    TextField("Tên ứng dụng (VD: YouTube Kids, Roblox...)", text: $name)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Biểu tượng")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(iconChoices, id: \.self) { icon in
                                    Button {
                                        symbolName = icon
                                    } label: {
                                        Image(systemName: icon)
                                            .font(.title3)
                                            .foregroundStyle(symbolName == icon ? .white : Color(hex: colorHex))
                                            .frame(width: 42, height: 42)
                                            .background(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .fill(symbolName == icon ? Color(hex: colorHex) : Color(hex: colorHex).opacity(0.14))
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 4)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Màu đại diện")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        HStack(spacing: 12) {
                            ForEach(colorChoices, id: \.self) { hex in
                                Button {
                                    colorHex = hex
                                } label: {
                                    Circle()
                                        .fill(Color(hex: hex))
                                        .frame(width: 28, height: 28)
                                        .overlay(
                                            Circle()
                                                .strokeBorder(Color.white, lineWidth: colorHex == hex ? 3 : 0)
                                                .padding(2)
                                        )
                                        .shadow(color: colorHex == hex ? Color(hex: hex).opacity(0.5) : .clear, radius: 4)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    // Hạn mức mỗi ngày
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Label("Hạn mức mỗi ngày", systemImage: "sun.max.fill")
                                .foregroundStyle(.primary)
                            Spacer()
                            Text("\(dailyLimitMinutes) phút")
                                .font(.headline.monospacedDigit())
                                .foregroundStyle(AppTheme.parentAccent)
                        }
                        Slider(
                            value: Binding(
                                get: { Double(dailyLimitMinutes) },
                                set: { newVal in
                                    let snapped = max(5, Int(round(newVal / 5.0)) * 5)
                                    dailyLimitMinutes = snapped
                                    if sessionLimitMinutes > snapped {
                                        sessionLimitMinutes = snapped
                                    }
                                }
                            ),
                            in: 5...180,
                            step: 5
                        )
                        .tint(AppTheme.parentAccent)
                    }
                    .padding(.vertical, 4)

                    // Hạn mức mỗi phiên (LUÔN <= hạn mức mỗi ngày)
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Label("Hạn mức mỗi phiên", systemImage: "timer")
                                .foregroundStyle(.primary)
                            Spacer()
                            Text("\(sessionLimitMinutes) phút")
                                .font(.headline.monospacedDigit())
                                .foregroundStyle(AppTheme.calmMint)
                        }
                        Slider(
                            value: Binding(
                                get: { Double(min(sessionLimitMinutes, dailyLimitMinutes)) },
                                set: { newVal in
                                    let snapped = max(5, min(dailyLimitMinutes, Int(round(newVal / 5.0)) * 5))
                                    sessionLimitMinutes = snapped
                                }
                            ),
                            in: 5...Double(max(5, dailyLimitMinutes)),
                            step: 5
                        )
                        .tint(AppTheme.calmMint)
                    }
                    .padding(.vertical, 4)

                    // Tóm tắt trực quan
                    HStack(spacing: 10) {
                        Image(systemName: "info.circle.fill")
                            .foregroundStyle(AppTheme.parentAccent)
                        Text(previewApp.budgetSummaryText)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Giới hạn thời gian (Tổng phiên ≤ Hạn mức ngày)")
                }

                Section("Lời nhắn dịu nhẹ riêng (tuỳ chọn)") {
                    TextField(
                        "Để trống để dùng lời nhắn mặc định của Cú Nhỏ",
                        text: $customGentleMessage,
                        axis: .vertical
                    )
                    .lineLimit(2...4)

                    Toggle("Đang bật theo dõi ứng dụng này", isOn: $isEnabled)
                        .tint(AppTheme.parentAccent)
                }

                if let existing = existingApp {
                    Section {
                        Button(role: .destructive) {
                            timeManager.deleteApp(id: existing.id)
                            dismiss()
                        } label: {
                            HStack {
                                Spacer()
                                Label("Xóa ứng dụng khỏi danh sách", systemImage: "trash")
                                Spacer()
                            }
                        }
                    }
                }
            }
            .navigationTitle(existingApp == nil ? "Thêm ứng dụng" : "Chỉnh sửa ứng dụng")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        saveApp()
                    }
                    .fontWeight(.semibold)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private var previewApp: ManagedApp {
        ManagedApp(
            id: existingApp?.id ?? UUID(),
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            symbolName: symbolName,
            colorHex: colorHex,
            dailyLimitMinutes: dailyLimitMinutes,
            sessionLimitMinutes: min(sessionLimitMinutes, dailyLimitMinutes),
            isEnabled: isEnabled,
            isManuallyLocked: existingApp?.isManuallyLocked ?? false,
            extraGrantedTodayMinutes: existingApp?.extraGrantedTodayMinutes ?? 0,
            extraGrantedDateKey: existingApp?.extraGrantedDateKey ?? "",
            customGentleMessage: customGentleMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }

    private func saveApp() {
        timeManager.upsertApp(previewApp)
        dismiss()
    }
}
