import SwiftUI

enum Theme {
    // MARK: - Primary Colors (System-based)

    /// Use system accent color for primary actions
    static var accent: Color {
        Color.accentColor
    }

    // MARK: - Stage Colors (Cupertino-inspired, vibrant but professional)

    static var ideas: Color {
        Color(red: 0.56, green: 0.35, blue: 0.76)  // Soft purple
    }

    static var exploration: Color {
        Color(red: 0.95, green: 0.60, blue: 0.20)  // Warm orange
    }

    static var prototyping: Color {
        Color(red: 0.20, green: 0.68, blue: 0.78)  // Teal blue
    }

    static var production: Color {
        Color(red: 0.30, green: 0.75, blue: 0.40)  // Fresh green
    }

    static var compost: Color {
        Color(NSColor.systemGray)
    }

    // MARK: - Semantic UI Colors (Adaptive)

    static var textPrimary: Color {
        Color(NSColor.labelColor)
    }

    static var textSecondary: Color {
        Color(NSColor.secondaryLabelColor)
    }

    static var textMuted: Color {
        Color(NSColor.tertiaryLabelColor)
    }

    static var background: Color {
        Color(NSColor.windowBackgroundColor)
    }

    static var cardBackground: Color {
        Color(NSColor.controlBackgroundColor)
    }

    static var cardBorder: Color {
        Color(NSColor.separatorColor)
    }

    // MARK: - Stage Color Helpers

    static func stageColor(for stage: CardStage) -> Color {
        switch stage {
        case .ideas: return ideas
        case .exploration: return exploration
        case .prototyping: return prototyping
        case .production: return production
        case .compost: return compost
        }
    }

    static func stageBackgroundColor(for stage: CardStage) -> Color {
        stageColor(for: stage).opacity(0.12)
    }

    // MARK: - Background Gradient (subtle, professional)

    static var backgroundGradientEnd: Color {
        Color(NSColor.windowBackgroundColor).opacity(0.95)
    }

    // MARK: - Feature Highlight Colors (for Welcome screen)

    static var creativeLight: Color { ideas }
    static var warmLight: Color { exploration }
    static var clearLight: Color { Color(NSColor.systemBlue) }

    // MARK: - Card Styling

    static var cardShadowColor: Color {
        Color.black.opacity(0.08)
    }

    static var cardHoverShadowColor: Color {
        Color.black.opacity(0.12)
    }
}

// MARK: - Color Extensions

extension Color {
    // Non-optional initializer (for backwards compatibility)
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

    // Optional initializer for validating hex strings
    init?(hex: String?) {
        guard let hex = hex else { return nil }

        let cleanHex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard [3, 6, 8].contains(cleanHex.count) else { return nil }

        var int: UInt64 = 0
        guard Scanner(string: cleanHex).scanHexInt64(&int) else { return nil }

        let a, r, g, b: UInt64
        switch cleanHex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            return nil
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }

    // Convert Color to hex string
    var hexString: String? {
        guard let components = NSColor(self).cgColor.components else { return nil }

        let r = Int(components[0] * 255)
        let g = Int(components[1] * 255)
        let b = Int(components[2] * 255)

        return String(format: "#%02X%02X%02X", r, g, b)
    }
}
