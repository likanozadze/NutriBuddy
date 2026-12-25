//
//  LilacTheme.swift
//  NutriBuddyApp
//
//  Colours for the lilac design. Each has a light and a dark value and follows
//  the iPhone's appearance setting.
//

import SwiftUI

extension Color {
    private static func hex(_ value: UInt32) -> Color {
        Color(uiColor: UIColor(hex: value))
    }

    private static func adaptive(_ light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { UIColor(hex: $0.userInterfaceStyle == .dark ? dark : light) })
    }

    /// See-through white, for shapes that let the glow behind them show.
    private static func whiteVeil(_ light: CGFloat, dark: CGFloat) -> Color {
        Color(uiColor: UIColor { UIColor(white: 1, alpha: $0.userInterfaceStyle == .dark ? dark : light) })
    }

    /// Main text and main buttons: near-black in light, near-white in dark.
    static let ink = adaptive(0x121214, dark: 0xF5F3FA)
    /// Text and icons on top of an `ink` shape.
    static let onInk = adaptive(0xFFFFFF, dark: 0x17141F)
    /// Secondary text on cards or the plain screen background.
    static let inkSecondary = adaptive(0x66666E, dark: 0xA5A2B3)
    /// Secondary text placed directly on the glow, where grey is too faint.
    static let inkOnGlow = adaptive(0x3A3350, dark: 0xD3CAF0)

    static let screenBackground = adaptive(0xF0F0F4, dark: 0x121017)
    static let card = adaptive(0xFFFFFF, dark: 0x1E1B26)
    static let tile = adaptive(0xF7F7FA, dark: 0x292633)
    /// Card for a less important choice, quieter than `card`.
    static let quietCard = adaptive(0xF7F7FA, dark: 0x191620)
    /// A food row while it is swiped to delete.
    static let swipedRow = adaptive(0xE6E6EB, dark: 0x2E2A39)
    static let track = adaptive(0xE6E6EB, dark: 0x3A3646)
    static let hairline = adaptive(0xECECF1, dark: 0x2D2A37)
    /// Use with a low opacity.
    static let cardShadow = adaptive(0x121214, dark: 0x000000)

    /// Violet text, icons, outlines and progress. Never used for a macro.
    static let violet = adaptive(0x7A4FE0, dark: 0xB69CFF)
    /// Violet shape with white text or a white icon on it.
    static let violetFill = hex(0x7A4FE0)
    /// Between the two: seen against both `track` and `ink`, and under the calendar's white numbers.
    static let violetMedium = adaptive(0x7A4FE0, dark: 0x8F68F2)
    static let violetSoft = adaptive(0xEFE9FD, dark: 0x352A57)

    static let glowLight = adaptive(0xE9E0FD, dark: 0x2A2145)
    static let glowDeep = adaptive(0xA98BF2, dark: 0x6A48C4)

    /// Days in the week strip, which sit on the glow.
    static let dayPill = whiteVeil(0.5, dark: 0.07)
    static let dayPillSelected = whiteVeil(0.95, dark: 0.2)
    static let dayCircle = whiteVeil(1, dark: 0.12)
    static let dayCircleFuture = whiteVeil(0.35, dark: 0.04)
    static let dayBadgeBorder = adaptive(0xFFFFFF, dark: 0x2A2145)
    /// Onboarding steps still to come.
    static let stepAhead = whiteVeil(0.7, dark: 0.2)

    /// Short messages such as "Profile saved". Dark in both, with white text.
    static let toast = adaptive(0x121214, dark: 0x3A3648)
    static let toastAction = hex(0xE9E0FD)

    /// Behind and over the camera picture, which looks the same in light and dark.
    static let scannerBackground = hex(0x1F1C29)
    /// Lighter than `card` in dark, so it stands out from the camera's dark cover.
    static let scannerCard = adaptive(0xFFFFFF, dark: 0x2D293A)
    static let scannerLine = hex(0xA98BF2)

    /// Low-calorie warning.
    static let warningBackground = adaptive(0xFFF4DE, dark: 0x3B2D14)
    static let warningText = adaptive(0x7A4B00, dark: 0xFFCB73)

    static let macroProtein = hex(0xF0A35E)
    static let macroCarbs = hex(0x5B8DEF)
    static let macroFat = hex(0xEE7FA6)
    static let macroFiber = hex(0x5CC46A)
}

private extension UIColor {
    convenience init(hex value: UInt32) {
        self.init(red: CGFloat((value >> 16) & 0xFF) / 255,
                  green: CGFloat((value >> 8) & 0xFF) / 255,
                  blue: CGFloat(value & 0xFF) / 255,
                  alpha: 1)
    }
}

/// One colour, icon and name per macro, so they look the same on every screen.
enum MacroKind: CaseIterable, Identifiable {
    case protein, carbs, fat, fiber

    var id: Self { self }

    var name: String {
        switch self {
        case .protein: return "Protein"
        case .carbs: return "Carbs"
        case .fat: return "Fat"
        case .fiber: return "Fiber"
        }
    }

    var color: Color {
        switch self {
        case .protein: return .macroProtein
        case .carbs: return .macroCarbs
        case .fat: return .macroFat
        case .fiber: return .macroFiber
        }
    }

    var icon: String {
        switch self {
        case .protein: return "fish.fill"
        case .carbs: return "bolt.fill"
        case .fat: return "drop.fill"
        case .fiber: return "leaf.fill"
        }
    }
}
