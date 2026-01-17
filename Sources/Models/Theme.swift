import SwiftUI

enum Theme {
    // RMLAB Brand Colors
    static let richPlum = Color(hex: "2D1B4E")
    static let richPlumDark = Color(hex: "4C1D95")

    static let warmLight = Color(hex: "ED8936")
    static let warmDark = Color(hex: "C05621")

    static let clearLight = Color(hex: "38B2AC")
    static let clearDark = Color(hex: "2C7A7B")

    static let creativeLight = Color(hex: "9F7AEA")
    static let creativeDark = Color(hex: "6B46C1")

    static let positiveLight = Color(hex: "48BB78")
    static let positiveDark = Color(hex: "2F7D32")

    // UI Colors
    static let cardBackground = Color.white
    static let cardBorder = Color(hex: "E2E8F0")
    static let textPrimary = richPlum
    static let textSecondary = Color(hex: "4A5568")
    static let textMuted = Color(hex: "718096")
    static let background = Color(hex: "F8F9FA")
    static let backgroundGradientEnd = Color(hex: "E9ECEF")

    static func stageColor(for stage: CardStage) -> Color {
        switch stage {
        case .exploration: return warmLight
        case .prototyping: return clearLight
        case .production: return positiveLight
        case .ideas: return creativeLight
        case .compost: return textMuted
        }
    }

    static func stageBorderColor(for stage: CardStage) -> Color {
        switch stage {
        case .exploration: return warmDark
        case .prototyping: return clearDark
        case .production: return positiveDark
        case .ideas: return creativeDark
        case .compost: return textMuted
        }
    }
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
