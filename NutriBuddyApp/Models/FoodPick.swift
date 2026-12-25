//
//  FoodPick.swift
//  NutriBuddyApp
//

import Foundation

/// A food that can be added: eaten before, found by search, or scanned.
struct FoodPick: Identifiable, Hashable {
    let id: String
    let name: String
    // For foods entered by the serving these are per serving, because a
    // serving is stored as 100 g.
    let caloriesPer100g: Double
    let proteinPer100g: Double
    let carbsPer100g: Double
    let fatPer100g: Double
    let fiberPer100g: Double
    let sugarPer100g: Double
    /// Set only for foods entered by the serving.
    var servingSize: Double?
    /// The amount to suggest: what was eaten last time, or a typical portion.
    var suggestedGrams: Double
    var timesUsed = 0
    var brand: String?
    /// False when the database has no fiber number. It then counts as 0.
    var hasFiber = true

    var servings: Double? { servingSize.map { suggestedGrams / $0 } }

    /// How many pieces to suggest, for foods people count. Nil when the weight isn't
    /// whole or half pieces, because then it was probably weighed.
    var pieces: Double? {
        guard servingSize == nil, let pieceGrams = PortionType.wholePieceGrams(forFoodNamed: name) else { return nil }
        let halves = suggestedGrams / pieceGrams * 2
        guard halves >= 1, abs(halves - halves.rounded()) < 0.001 else { return nil }
        return halves.rounded() / 2
    }

    func amount(_ per100g: Double) -> Double { per100g * suggestedGrams / 100 }
}

extension FoodPick {
    /// Foods logged before, newest first, each with the amount eaten last time.
    static func recents(from entries: [FoodEntry]) -> [FoodPick] {
        Dictionary(grouping: entries) { entry in
            "\(entry.name)|\(entry.caloriesPer100g)|\(entry.proteinPer100g)|\(entry.carbsPer100g)|\(entry.fatPer100g)|\(entry.isServingMode)"
        }
        .compactMap { key, entries -> (date: Date, pick: FoodPick)? in
            guard let last = entries.max(by: { $0.date < $1.date }) else { return nil }
            return (last.date, FoodPick(last, id: key, timesUsed: entries.count))
        }
        .sorted { $0.date == $1.date ? $0.pick.name < $1.pick.name : $0.date > $1.date }
        .map(\.pick)
    }

    /// A food already in the log, with the amount it was logged with.
    init(_ entry: FoodEntry, id: String = "logged", timesUsed: Int = 0) {
        self.init(
            id: id,
            name: entry.name,
            caloriesPer100g: entry.caloriesPer100g,
            proteinPer100g: entry.proteinPer100g,
            carbsPer100g: entry.carbsPer100g,
            fatPer100g: entry.fatPer100g,
            fiberPer100g: entry.fiberPer100g,
            sugarPer100g: entry.sugarPer100g,
            servingSize: entry.isServingMode ? (entry.servingSize ?? 100) : nil,
            suggestedGrams: entry.grams,
            timesUsed: timesUsed
        )
    }

    init(_ food: BasicFood) {
        self.init(
            id: "usda-\(food.id)",
            name: food.name,
            caloriesPer100g: food.caloriesPer100g,
            proteinPer100g: food.proteinPer100g,
            carbsPer100g: food.carbsPer100g,
            fatPer100g: food.fatPer100g,
            fiberPer100g: food.fiberPer100g ?? 0,
            sugarPer100g: food.sugarPer100g,
            suggestedGrams: Self.typicalGrams(for: food.name),
            hasFiber: food.fiberPer100g != nil
        )
    }

    init(_ food: APIFood) {
        self.init(
            id: "usda-\(food.id)",
            name: food.name,
            caloriesPer100g: food.caloriesPer100g,
            proteinPer100g: food.proteinPer100g,
            carbsPer100g: food.carbsPer100g,
            fatPer100g: food.fatPer100g,
            fiberPer100g: food.fiberPer100g,
            sugarPer100g: food.sugarPer100g,
            suggestedGrams: Self.typicalGrams(for: food.name),
            brand: food.brand,
            hasFiber: food.hasFiber
        )
    }

    init(_ food: BarcodeFood) {
        self.init(
            id: "barcode-\(food.barcode)",
            name: food.name,
            caloriesPer100g: food.caloriesPer100g,
            proteinPer100g: food.proteinPer100g,
            carbsPer100g: food.carbsPer100g,
            fatPer100g: food.fatPer100g,
            fiberPer100g: food.fiberPer100g,
            sugarPer100g: food.sugarPer100g,
            suggestedGrams: food.defaultPortion ?? 100,
            brand: food.brand,
            hasFiber: food.hasFiber
        )
    }

    private static func typicalGrams(for name: String) -> Double {
        let name = name.lowercased()
        if ["snickers", "candy", "chocolate bar"].contains(where: name.contains) { return 30 }
        return PortionType.wholePieceGrams(forFoodNamed: name) ?? 100
    }
}
