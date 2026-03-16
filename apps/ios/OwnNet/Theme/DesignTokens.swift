import SwiftUI

// MARK: - Design Tokens
// Ported from design-tokens.ts — aerospace-inspired layout system.
// 4px base unit grid, platform-branded colors, elevation via shadow.
// Persisted via @AppStorage (UserDefaults) for SwiftUI.

// MARK: - Theme Mode

enum ThemeMode: String, CaseIterable, Identifiable {
    case light, dark, system
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .light: "Light"
        case .dark: "Dark"
        case .system: "System"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .light: .light
        case .dark: .dark
        case .system: nil
        }
    }
}

// MARK: - Accent Presets

struct AccentPreset: Identifiable {
    let id = UUID()
    let name: String
    let primary: Color
    let primaryHex: String
    let hover: Color

    static let presets: [AccentPreset] = [
        .init(name: "Riso Orange", primary: Color(hex: "#FF6B4A"), primaryHex: "#FF6B4A", hover: Color(hex: "#E35332")),
        .init(name: "Ocean Blue", primary: Color(hex: "#2B579A"), primaryHex: "#2B579A", hover: Color(hex: "#1E3D6B")),
        .init(name: "Forest Green", primary: Color(hex: "#00A99D"), primaryHex: "#00A99D", hover: Color(hex: "#008F85")),
        .init(name: "Sunset Pink", primary: Color(hex: "#FF48B0"), primaryHex: "#FF48B0", hover: Color(hex: "#E33A9C")),
        .init(name: "Royal Purple", primary: Color(hex: "#9D7AD2"), primaryHex: "#9D7AD2", hover: Color(hex: "#8562C0")),
        .init(name: "Slate Gray", primary: Color(hex: "#6B7280"), primaryHex: "#6B7280", hover: Color(hex: "#4B5563")),
    ]
}

// MARK: - Theme Colors

/// Color tokens for light and dark modes.
/// Matches the CSS variables from the web app.
enum ThemeColors {
    // Light theme
    static let lightBackground = Color(hex: "#F7F6F3")
    static let lightBackgroundSecondary = Color(hex: "#EFEEEB")
    static let lightCard = Color.white
    static let lightForeground = Color(hex: "#2D2D2D")
    static let lightForegroundMuted = Color(hex: "#6B6B6B")

    // Dark theme
    static let darkBackground = Color(hex: "#0B1020")
    static let darkBackgroundSecondary = Color(hex: "#121A2B")
    static let darkCard = Color(hex: "#151D31")
    static let darkForeground = Color(hex: "#F5EFE5")
    static let darkForegroundMuted = Color(hex: "#9AA5BD")
}

// MARK: - Spacing (4px base unit grid)

/// Spacing tokens based on 4px base unit. Use for padding, margin, and gap.
enum Spacing {
    static let unit: CGFloat = 4

    static let half: CGFloat = 2      // 0.5x — hairline
    static let xs: CGFloat = 4        // 1x — tightest gap
    static let sm: CGFloat = 6        // 1.5x — compact inline
    static let md: CGFloat = 8        // 2x — standard inline
    static let lg: CGFloat = 12       // 3x — card content padding
    static let xl: CGFloat = 16       // 4x — masonry gap
    static let xxl: CGFloat = 20      // 5x — expanded gap
    static let section: CGFloat = 24  // 6x — section separation
    static let large: CGFloat = 32    // 8x — large gaps
    static let page: CGFloat = 48     // 12x — page rhythm
}

// MARK: - Border Radius

enum Radius {
    static let sm: CGFloat = 4      // badges, small chips
    static let md: CGFloat = 8      // cards, modals, inputs
    static let lg: CGFloat = 12     // large containers
    static let xl: CGFloat = 16     // floating panels
    static let full: CGFloat = 9999 // pills, avatars
}

// MARK: - Typography Scale

enum TypographyScale {
    static let title: CGFloat = 16      // page headings
    static let body: CGFloat = 14       // card titles, primary text
    static let caption: CGFloat = 13    // descriptions, secondary
    static let label: CGFloat = 12      // dates, metadata, tags
    static let micro: CGFloat = 10      // badge counts, tiny
}

// MARK: - Information Density

enum Density {
    static let minTouchTarget: CGFloat = 44    // Apple HIG + WCAG 2.5.5
    static let badgeHeight: CGFloat = 24
    static let badgePaddingX: CGFloat = 8
    static let badgePaddingY: CGFloat = 4
    static let badgeIconSize: CGFloat = 12
    static let cardBorderLeftWidth: CGFloat = 3
    static let domainBadgeMaxWidth: CGFloat = 120
    static let authorNameMaxWidth: CGFloat = 140
}

// MARK: - Truncation

enum Truncation {
    static let cardTitle = 2
    static let cardDescription = 3
    static let cardSummary = 2
    static let notePreview = 6
    static let redditTitle = 3
}

// MARK: - Grid / Masonry

enum GridConfig {
    static let gap: CGFloat = Spacing.xl
    static let gapCompact: CGFloat = Spacing.lg
    static let gapExpanded: CGFloat = Spacing.xxl
    static let itemSpacing: CGFloat = Spacing.xl

    /// Column count based on horizontal size class
    static func columns(for width: CGFloat) -> Int {
        switch width {
        case ..<375: 1
        case ..<640: 2
        case ..<768: 2
        case ..<1024: 3
        case ..<1280: 4
        case ..<1536: 5
        default: 6
        }
    }
}

// MARK: - Shadows

extension View {
    func cardShadow() -> some View {
        shadow(color: .black.opacity(0.06), radius: 2, x: 0, y: 1)
            .shadow(color: .black.opacity(0.04), radius: 1, x: 0, y: 1)
    }

    func cardHoverShadow() -> some View {
        shadow(color: .black.opacity(0.08), radius: 6, x: 0, y: 4)
            .shadow(color: .black.opacity(0.04), radius: 2, x: 0, y: 2)
    }

    func modalShadow() -> some View {
        shadow(color: .black.opacity(0.12), radius: 20, x: 0, y: 12)
            .shadow(color: .black.opacity(0.06), radius: 6, x: 0, y: 4)
    }
}
