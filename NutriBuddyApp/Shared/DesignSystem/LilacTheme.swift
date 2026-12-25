//
//  LilacTheme.swift
//  NutriBuddyApp
//
//  Colours for the lilac design. The design is light only, so these are fixed
//  values and the app is locked to light mode in `MainAppView`.
//

import SwiftUI

extension Color {
    private static func hex(_ value: UInt32, opacity: Double = 1) -> Color {
        Color(.sRGB,
              red: Double((value >> 16) & 0xFF) / 255,
              green: Double((value >> 8) & 0xFF) / 255,
              blue: Double(value & 0xFF) / 255,
              opacity: opacity)
    }

    /// Main text and main buttons.
    static let ink = hex(0x121214)
    /// Secondary text on white cards or the plain screen background.
    static let inkSecondary = hex(0x66666E)
    /// Secondary text placed directly on the lilac glow, where grey is too faint.
    static let inkOnGlow = hex(0x3A3350)

    static let screenBackground = hex(0xF0F0F4)
    static let card = Color.white
    static let tile = hex(0xF7F7FA)
    static let track = hex(0xE6E6EB)
    static let hairline = hex(0xECECF1)

    /// Selected items and small accents. Never used for a macro.
    static let violet = hex(0x7A4FE0)
    static let violetSoft = hex(0xEFE9FD)

    static let glowLight = hex(0xE9E0FD)
    static let glowDeep = hex(0xA98BF2)

    /// Behind and over the camera picture.
    static let scannerBackground = hex(0x1F1C29)

    /// Low-calorie warning.
    static let warningBackground = hex(0xFFF4DE)
    static let warningText = hex(0x7A4B00)

    static let macroProtein = hex(0xF0A35E)
    static let macroCarbs = hex(0x5B8DEF)
    static let macroFat = hex(0xEE7FA6)
    static let macroFiber = hex(0x5CC46A)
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
