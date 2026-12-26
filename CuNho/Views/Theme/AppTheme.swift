import SwiftUI

public enum AppTheme {
    // MARK: - Parent Palette (Minimalist Modern iOS)
    public static let parentAccent = Color(hex: "#5558E8")
    public static let parentAccentSoft = Color(hex: "#EEF0FF")
    public static let calmMint = Color(hex: "#10B981")
    public static let gentleAmber = Color(hex: "#F59E0B")
    public static let softCoral = Color(hex: "#F43F5E")
    public static let starGold = Color(hex: "#F59E0B")

    // MARK: - Kid Pastel Palette (Warm, Dreamy, Non-Punitive)
    public static let kidSkyTop = Color(hex: "#9B96E8")
    public static let kidSkyMid = Color(hex: "#DFBFE8")
    public static let kidSkyBottom = Color(hex: "#FCE0C6")
    public static let kidCardSurface = Color.white.opacity(0.84)
    public static let kidTextPrimary = Color(hex: "#2D274B")
    public static let kidTextSecondary = Color(hex: "#5A537B")
    public static let kidMintStart = Color(hex: "#34D399")
    public static let kidMintEnd = Color(hex: "#10B981")
    public static let kidGoldLight = Color(hex: "#FEF3C7")

    public static var kidTwilightGradient: LinearGradient {
        LinearGradient(
            colors: [kidSkyTop, kidSkyMid, kidSkyBottom],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    public static var kidCalmTimerGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: "#E0F2FE"), Color(hex: "#EDE9FE"), Color(hex: "#FEF3C7")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

public extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (85, 88, 232)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: 1.0
        )
    }
}

public struct ParentCardModifier: ViewModifier {
    public var padding: CGFloat = 16

    public func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color(uiColor: .secondarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.05), lineWidth: 0.75)
            )
            .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 3)
    }
}

public extension View {
    func parentCard(padding: CGFloat = 16) -> some View {
        modifier(ParentCardModifier(padding: padding))
    }
}
