# Cú Nhỏ — Ứng dụng iOS Quản lý Thời gian Sử dụng Dịu Nhẹ cho Bé

**Cú Nhỏ** là ứng dụng iOS Native (SwiftUI, iOS 17+) được thiết kế để cài đặt **hoàn toàn miễn phí** bằng tài khoản Apple ID cá nhân (thông qua **SideStore / AltStore** hoặc Xcode Personal Team), không yêu cầu tài khoản Apple Developer trả phí (\$99/năm).

---

## Tính năng nổi bật

1. **Giao diện 2 sắc thái (Dual-Tone UI)**:
   - **Góc Phụ huynh**: Tối giản, tinh tế chuẩn iOS, bảo vệ bằng **Face ID / Touch ID + mã PIN 4 số**.
   - **Màn hình của bé**: Màu pastel hoàng hôn ấm áp, linh vật **Cú Nhỏ** chuyển động dịu nhẹ, lời nhắn tích cực không gây hụt hẫng.
2. **Hỗ trợ linh hoạt cả 2 chế độ thiết bị**:
   - **Dùng chung máy với bố mẹ**: Bật nhanh phiên cho bé trước khi đưa máy.
   - **Máy riêng của bé**: Tự động kiểm soát khi bé mở/đóng ứng dụng qua Phím tắt iOS, khóa toàn bộ thao tác chỉnh sửa bằng PIN phụ huynh.
3. **Quy tắc toán học thông minh: Hạn mức phiên ≤ Hạn mức ngày**:
   - Thiết lập riêng **Hạn mức mỗi ngày** và **Hạn mức mỗi phiên** cho từng ứng dụng (YouTube Kids, Roblox, YouTube, TikTok, Safari, Minecraft...).
   - Phiên kế tiếp luôn tự động co lại theo phần còn dư trong ngày (`min(hạn_mức_phiên, còn_lại_trong_ngày)`) và hỗ trợ thêm **Hạn mức tổng toàn máy mỗi ngày** -> đảm bảo tổng các phiên **không bao giờ vượt quá hạn mức ngày**.
4. **Nhắc nhở dịu nhẹ + Live Activity + Màn hình khóa thân thiện**:
   - Thông báo dịu nhẹ trước **5 phút** và **1 phút** kèm 3 bản nhạc chuông êm dịu tích hợp sẵn (*Chuông gió*, *Đàn Kalimba*, *Hộp nhạc ru ngủ*).
   - **Live Activity** đếm ngược trực tiếp trên **Dynamic Island** và **Màn hình khóa**.
   - Màn hình khóa pastel với nút **"Con tắt ngay & Nhận ⭐"** và **"Xin bố mẹ thêm thời gian"** (cần Face ID / mã PIN phụ huynh để duyệt +5/+10/+15/+20 phút).
5. **Báo cáo Ngày / Tuần (Swift Charts) & Hũ Sao Thưởng**:
   - Biểu đồ 7 ngày và chi tiết theo từng ứng dụng.
   - Tự tặng **+1 ⭐** khi bé dừng đúng giờ, theo dõi chuỗi ngày ngoan và đổi quà gia đình.

---

## Hướng dẫn Build file `.ipa` miễn phí trên Windows / Linux (qua GitHub Actions)

Vì bạn không cần máy Mac:

1. Đẩy thư mục `CuNho` lên một repository GitHub (công khai hoặc riêng tư đều được; GitHub cấp phút chạy macOS miễn phí cho repo công khai).
2. Vào tab **Actions** trên GitHub -> chọn workflow **Build Unsigned iOS IPA (AltStore / SideStore)** -> bấm **Run workflow** (hoặc tự chạy mỗi khi `git push`).
3. Sau khoảng 3–5 phút, tải về Artifact **CuNho-iOS-IPA** gồm 2 file:
   - **`CuNho-Full.ipa`** *(Khuyên dùng)*: Đầy đủ tính năng gồm cả **Live Activity** (dùng 2 App IDs).
   - **`CuNho-NoExtensions.ipa`**: Bản siêu gọn chỉ dùng **1 App ID** (dùng nếu Apple ID miễn phí của bạn đang cài nhiều app sideload khác).

---

## Hướng dẫn cài lên iPhone / iPad miễn phí (SideStore / AltStore)

### Cách 1: SideStore (Khuyên dùng — tự gia hạn trên máy không cần bật PC)
1. Cài **SideStore** lên iPhone/iPad (chỉ cần cắm máy tính 1 lần đầu để tạo pairing file).
2. Tải file `CuNho-Full.ipa` về ứng dụng **Tệp (Files)** trên iPhone/iPad.
3. Mở **SideStore -> My Apps -> dấu `+`** -> chọn `CuNho-Full.ipa` -> đăng nhập Apple ID miễn phí của bạn để ký và cài.
4. Vào **Cài đặt iOS -> Cài đặt chung -> Quản lý VPN & Thiết bị** -> chọn **Tin cậy** chứng chỉ Apple ID của bạn (và bật *Chế độ nhà phát triển* nếu iOS hỏi).
5. Gia hạn lại 1 lần mỗi 7 ngày ngay trên iPhone/iPad (dữ liệu và sao thưởng của bé được giữ nguyên hoàn toàn).

### Cách 2: AltStore
1. Cài **AltServer** trên Windows/Mac và cài **AltStore** lên iPhone/iPad.
2. Mở `CuNho-Full.ipa` bằng **AltStore** để cài trực tiếp.

---

## Hướng dẫn nối Tự động hóa Phím tắt (Shortcuts Automation) để tự khóa ứng dụng

1. Mở app **Cú Nhỏ**, hoàn tất 3 bước thiết lập ban đầu (tên bé, chế độ máy, mã PIN 4 số) và bấm **Cho phép Thông báo**.
2. Trong Cú Nhỏ, mở mục **Hướng dẫn cài Tự động hóa Phím tắt** (hoặc làm theo 2 bước sau trong ứng dụng **Phím tắt / Shortcuts** của iOS):
   - **Tự động hóa 1 — Khi bé MỞ ứng dụng (VD: YouTube Kids)**:
     - Trigger: `Ứng dụng` -> chọn `YouTube Kids` -> `Được mở` -> **`Chạy ngay lập tức`** (tắt *Thông báo khi chạy*).
     - Hành động 1: **`Kiểm tra & Bắt đầu giờ bé dùng`** (chọn `YouTube Kids`).
     - Hành động 2: **`Nếu`** kết quả bước trên **`Là Có`** -> chạy **`Mở màn hình khóa dịu nhẹ Cú Nhỏ`** *(tuỳ chọn thêm hành động `Khóa màn hình` của iOS)*.
   - **Tự động hóa 2 — Khi bé ĐÓNG ứng dụng**:
     - Trigger: `Ứng dụng` -> chọn `YouTube Kids` -> `Được đóng` -> **`Chạy ngay lập tức`**.
     - Hành động 1: **`Kết thúc phiên dùng của bé`**.

---

## Cấu trúc mã nguồn

- `Shared/Models/`: Mô hình dữ liệu (`ManagedApp`, `UsageRecord`, `StarReward`, `AppSettings`, `SessionAttributes`).
- `Shared/Persistence/`: Lưu trữ cục bộ an toàn (`AppStoreStorage`).
- `CuNho/Services/`: Động cơ tính thời gian (`TimeManager`), thông báo & âm thanh (`GentleNotificationService`), Live Activity (`LiveActivityManager`), xác thực phụ huynh (`ParentAuthService`).
- `CuNho/Intents/`: Tích hợp Apple Shortcuts (`KidTimeShortcuts`).
- `CuNho/Views/`: Giao diện 2 sắc thái Phụ huynh (`Parent/`) và Bé (`Kid/`), linh vật vector (`OwlMascotView`), Onboarding.
- `CuNhoLiveActivity/`: Widget Extension hiển thị đếm ngược trên Dynamic Island & Màn hình khóa.
- `project.yml` & `.github/workflows/build-ipa.yml`: Cấu hình XcodeGen và CI tự động build `.ipa`.
