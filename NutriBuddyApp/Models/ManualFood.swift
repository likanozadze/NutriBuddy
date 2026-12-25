//
//  ManualFood.swift
//  NutriBuddyApp
//

import Foundation

enum NutritionInputMode: String, CaseIterable, Identifiable {
    // The raw values are saved with each food, so they can't change.
    case grams = "Grams"
    case servings = "Servings"

    var id: Self { self }
    /// What the numbers on the form are measured against.
    var basis: String { self == .grams ? "per 100 g" : "per serving" }
}

/// What has been typed into the manual entry form.
struct ManualFood {
    var name = ""
    var mode: NutritionInputMode = .grams
    var amount = ""
    var calories = ""
    var protein = ""
    var carbs = ""
    var fat = ""
    var fiber = ""
    var sugar = ""

    var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// A serving is stored as 100 g, so "per serving" numbers work as "per 100 g".
    var grams: Double {
        let value = Self.number(amount) ?? 0
        return mode == .grams ? value : value * 100
    }

    /// Optional numbers may be empty, but anything typed has to be a number.
    var isValid: Bool {
        !trimmedName.isEmpty && grams > 0 && Self.number(calories) != nil
            && [protein, carbs, fat, fiber, sugar].allSatisfy { $0.isEmpty || Self.number($0) != nil }
    }

    func total(_ field: KeyPath<ManualFood, String>) -> Double {
        (Self.number(self[keyPath: field]) ?? 0) * grams / 100
    }

    /// Reads a typed number with either a comma or a point. Nil for anything else.
    static func number(_ text: String) -> Double? {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")
        guard let value = Double(text), value.isFinite, value >= 0 else { return nil }
        return value
    }
}
