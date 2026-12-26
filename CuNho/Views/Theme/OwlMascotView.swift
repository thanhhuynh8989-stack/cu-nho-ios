import SwiftUI

public enum OwlMood {
    case happy
    case gentleWarning
    case sleepy
    case celebrating
}

/// Linh vật Cú Nhỏ vẽ vector thuần SwiftUI — sắc nét mọi độ phân giải, chuyển động thở dịu nhẹ.
public struct OwlMascotView: View {
    public let mood: OwlMood
    public var size: CGFloat = 140

    @State private var isFloating = false
    @State private var starTwinkle = false

    public init(mood: OwlMood, size: CGFloat = 140) {
        self.mood = mood
        self.size = size
    }

    public var body: some View {
        ZStack {
            // Hào quang dịu phía sau
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color(hex: "#FFF8DC").opacity(0.75), Color.clear],
                        center: .center,
                        startRadius: size * 0.1,
                        endRadius: size * 0.65
                    )
                )
                .frame(width: size * 1.35, height: size * 1.35)

            // Ngôi sao lấp lánh quanh bé Cú
            Group {
                Image(systemName: "sparkle")
                    .font(.system(size: size * 0.14, weight: .bold))
                    .foregroundStyle(Color(hex: "#FCD34D"))
                    .offset(x: -size * 0.52, y: -size * 0.36)
                    .scaleEffect(starTwinkle ? 1.15 : 0.8)

                Image(systemName: "star.fill")
                    .font(.system(size: size * 0.12))
                    .foregroundStyle(Color(hex: "#FDE68A"))
                    .offset(x: size * 0.54, y: -size * 0.28)
                    .scaleEffect(starTwinkle ? 0.85 : 1.18)

                if mood == .sleepy || mood == .celebrating {
                    Image(systemName: mood == .sleepy ? "moon.fill" : "star.fill")
                        .font(.system(size: size * 0.16))
                        .foregroundStyle(Color(hex: "#FBBF24"))
                        .offset(x: size * 0.45, y: size * 0.32)
                        .rotationEffect(.degrees(starTwinkle ? 8 : -8))
                }
            }
            .animation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true), value: starTwinkle)

            // Thân Cú Nhỏ
            ZStack {
                // Tai cú
                HStack(spacing: size * 0.36) {
                    OwlEarShape()
                        .fill(Color(hex: "#C8A387"))
                        .frame(width: size * 0.22, height: size * 0.22)
                        .rotationEffect(.degrees(-18))
                    OwlEarShape()
                        .fill(Color(hex: "#C8A387"))
                        .frame(width: size * 0.22, height: size * 0.22)
                        .rotationEffect(.degrees(18))
                }
                .offset(y: -size * 0.34)

                // Cánh hai bên
                HStack(spacing: size * 0.56) {
                    Capsule()
                        .fill(Color(hex: "#B88E72"))
                        .frame(width: size * 0.22, height: size * 0.42)
                        .rotationEffect(.degrees(mood == .celebrating ? 35 : 14))
                    Capsule()
                        .fill(Color(hex: "#B88E72"))
                        .frame(width: size * 0.22, height: size * 0.42)
                        .rotationEffect(.degrees(mood == .celebrating ? -35 : -14))
                }
                .offset(y: size * 0.06)

                // Thân tròn mũm mĩm
                RoundedRectangle(cornerRadius: size * 0.42, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "#D7B49A"), Color(hex: "#BE9578")],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: size * 0.78, height: size * 0.84)

                // Bụng kem ấm
                Ellipse()
                    .fill(Color(hex: "#FBF1E6"))
                    .frame(width: size * 0.50, height: size * 0.42)
                    .offset(y: size * 0.16)

                // Vòng mặt hình trái tim dịu
                HStack(spacing: -size * 0.06) {
                    Circle()
                        .fill(Color(hex: "#FBF1E6"))
                        .frame(width: size * 0.34, height: size * 0.34)
                    Circle()
                        .fill(Color(hex: "#FBF1E6"))
                        .frame(width: size * 0.34, height: size * 0.34)
                }
                .offset(y: -size * 0.10)

                // Đôi mắt theo tâm trạng
                HStack(spacing: size * 0.14) {
                    owlEye
                    owlEye
                }
                .offset(y: -size * 0.10)

                // Má hồng pastel
                HStack(spacing: size * 0.40) {
                    Ellipse()
                        .fill(Color(hex: "#F9A8D4").opacity(0.55))
                        .frame(width: size * 0.13, height: size * 0.07)
                    Ellipse()
                        .fill(Color(hex: "#F9A8D4").opacity(0.55))
                        .frame(width: size * 0.13, height: size * 0.07)
                }
                .offset(y: size * 0.01)

                // Mỏ cam dịu
                OwlBeakShape()
                    .fill(Color(hex: "#F59E0B"))
                    .frame(width: size * 0.12, height: size * 0.11)
                    .offset(y: -size * 0.01)

                // Hai bàn chân nhỏ
                HStack(spacing: size * 0.18) {
                    Capsule()
                        .fill(Color(hex: "#E89B54"))
                        .frame(width: size * 0.14, height: size * 0.06)
                    Capsule()
                        .fill(Color(hex: "#E89B54"))
                        .frame(width: size * 0.14, height: size * 0.06)
                }
                .offset(y: size * 0.41)
            }
            .offset(y: isFloating ? -4 : 4)
            .animation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true), value: isFloating)
        }
        .frame(width: size * 1.2, height: size * 1.1)
        .onAppear {
            isFloating = true
            starTwinkle = true
        }
    }

    @ViewBuilder
    private var owlEye: some View {
        switch mood {
        case .sleepy:
            // Mắt lim dim buồn ngủ dễ thương
            ArcEyeShape(smileUp: false)
                .stroke(Color(hex: "#4A3528"), style: StrokeStyle(lineWidth: max(2.5, size * 0.028), lineCap: .round))
                .frame(width: size * 0.14, height: size * 0.08)
        case .celebrating:
            // Mắt cười tít
            ArcEyeShape(smileUp: true)
                .stroke(Color(hex: "#4A3528"), style: StrokeStyle(lineWidth: max(2.5, size * 0.028), lineCap: .round))
                .frame(width: size * 0.14, height: size * 0.08)
        case .happy, .gentleWarning:
            ZStack {
                Circle()
                    .fill(Color(hex: "#3E2B20"))
                    .frame(width: size * 0.15, height: size * 0.15)
                Circle()
                    .fill(Color.white)
                    .frame(width: size * 0.05, height: size * 0.05)
                    .offset(x: size * 0.025, y: -size * 0.025)
                if mood == .gentleWarning {
                    // Mí mắt khẽ nghiêng nhẹ nhàng
                    Rectangle()
                        .fill(Color(hex: "#FBF1E6"))
                        .frame(width: size * 0.17, height: size * 0.05)
                        .offset(y: -size * 0.06)
                }
            }
        }
    }
}

private struct OwlEarShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY), control: CGPoint(x: rect.maxX, y: rect.midY * 0.7))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.minY), control: CGPoint(x: rect.minX, y: rect.midY * 0.7))
        p.closeSubpath()
        return p
    }
}

private struct OwlBeakShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.minY), control: CGPoint(x: rect.minX, y: rect.midY))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY), control: CGPoint(x: rect.midX, y: rect.minY - rect.height * 0.25))
        p.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.maxY), control: CGPoint(x: rect.maxX, y: rect.midY))
        p.closeSubpath()
        return p
    }
}

private struct ArcEyeShape: Shape {
    let smileUp: Bool
    func path(in rect: CGRect) -> Path {
        var p = Path()
        if smileUp {
            p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY), control: CGPoint(x: rect.midX, y: rect.minY))
        } else {
            p.move(to: CGPoint(x: rect.minX, y: rect.minY))
            p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY), control: CGPoint(x: rect.midX, y: rect.maxY))
        }
        return p
    }
}
