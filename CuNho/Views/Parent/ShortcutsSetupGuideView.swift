import SwiftUI
import UIKit

public struct ShortcutsSetupGuideView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var timeManager = TimeManager.shared

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Header giới thiệu
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(AppTheme.parentAccentSoft)
                                .frame(width: 56, height: 56)
                            Image(systemName: "bolt.circle.fill")
                                .font(.title)
                                .foregroundStyle(AppTheme.parentAccent)
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Khóa tự động miễn phí 100%")
                                .font(.headline)
                            Text("Kết nối Cú Nhỏ với ứng dụng Phím tắt (Shortcuts) có sẵn trên iOS — không cần tài khoản Developer trả phí.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .parentCard()

                    // Tự động hóa 1: Khi MỞ ứng dụng
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Phần 1: Khi bé MỞ ứng dụng", systemImage: "play.circle.fill")
                            .font(.headline)
                            .foregroundStyle(AppTheme.parentAccent)

                        guideStep(number: 1, text: "Mở ứng dụng **Phím tắt (Shortcuts)** trên iPhone/iPad -> chọn tab **Tự động hóa (Automation)** -> bấm **+**.")
                        guideStep(number: 2, text: "Chọn **Ứng dụng (App)** -> chọn ứng dụng bé dùng (VD: YouTube Kids, Roblox) -> tick **Được mở (Is Opened)** và chọn **Chạy ngay lập tức (Run Immediately)** (tắt 'Thông báo khi chạy').")
                        guideStep(number: 3, text: "Bấm **Tự động hóa trống mới** -> tìm hành động **Kiểm tra & Bắt đầu giờ bé dùng** (của Cú Nhỏ) và chọn đúng ứng dụng tương ứng.")
                        guideStep(number: 4, text: "Thêm hành động **Nếu (If)** kiểm tra kết quả của bước trên **Là Có (Is True)** -> bên trong nhánh Nếu, thêm hành động **Mở màn hình khóa dịu nhẹ Cú Nhỏ** (có thể thêm thêm hành động **Khóa màn hình** nếu muốn khóa hẳn máy).")
                    }
                    .parentCard()

                    // Tự động hóa 2: Khi ĐÓNG ứng dụng
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Phần 2: Khi bé ĐÓNG ứng dụng", systemImage: "stop.circle.fill")
                            .font(.headline)
                            .foregroundStyle(AppTheme.calmMint)

                        guideStep(number: 1, text: "Tạo Tự động hóa thứ hai cho cùng ứng dụng đó -> tick **Được đóng (Is Closed)** -> chọn **Chạy ngay lập tức**.")
                        guideStep(number: 2, text: "Thêm 1 hành động duy nhất: **Kết thúc phiên dùng của bé** (của Cú Nhỏ). Hệ thống sẽ tự lưu thời gian chuẩn xác và tự tặng ⭐ nếu bé tắt đúng giờ!")
                    }
                    .parentCard()

                    // Mẹo bổ sung với Thời gian sử dụng mặc định iOS
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Mẹo tăng cường cho máy riêng của bé", systemImage: "lightbulb.fill")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(AppTheme.gentleAmber)
                        Text("Bạn có thể kết hợp thêm tính năng **Giới hạn ứng dụng** có sẵn miễn phí trong *Cài đặt iOS -> Thời gian sử dụng* cùng mật mã phụ huynh để bé không thể tự tắt Phím tắt.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .parentCard()

                    // Nút mở nhanh Phím tắt & Xem thử Màn hình khóa
                    VStack(spacing: 10) {
                        Button {
                            if let url = URL(string: "shortcuts://") {
                                UIApplication.shared.open(url)
                            }
                        } label: {
                            Label("Mở ứng dụng Phím tắt ngay", systemImage: "arrow.up.forward.app.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(AppTheme.parentAccent))
                                .foregroundStyle(.white)
                        }

                        if let sampleApp = timeManager.managedApps.first {
                            Button {
                                dismiss()
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                                    timeManager.presentShield(for: sampleApp, reason: .sessionEnded)
                                }
                            } label: {
                                Label("Xem thử Màn hình Khóa Dịu Nhẹ", systemImage: "moon.stars.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 13)
                                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppTheme.parentAccentSoft))
                                    .foregroundStyle(AppTheme.parentAccent)
                            }
                        }
                    }
                }
                .padding()
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Tự động hóa Phím tắt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xong") { dismiss() }
                }
            }
        }
    }

    private func guideStep(number: Int, text: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Circle().fill(AppTheme.parentAccent))

            Text(text)
                .font(.subheadline)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
