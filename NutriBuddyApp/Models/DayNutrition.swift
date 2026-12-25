//
//  DayNutrition.swift
//  NutriBuddyApp
//

import Foundation

/// Totals for one day compared with the person's targets.
struct DayNutrition {
    struct Amount {
        let eaten: Int
        let target: Int

        init(eaten: Double, target: Double) {
            self.eaten = Int(eaten.rounded())
            // Cut off, not rounded, to match the target shown in onboarding and Profile.
            self.target = Int(target)
        }

        var isOver: Bool { eaten > target }
        /// How much is left, or how much over when `isOver`.
        var difference: Int { abs(target - eaten) }
        var progress: Double { target > 0 ? min(Double(eaten) / Double(target), 1) : 0 }
    }

    let calories: Amount
    private let macros: [MacroKind: Amount]

    init(foods: [FoodEntry], profile: UserProfile) {
        calories = Amount(eaten: NutritionCalculator.calculateTotalCalories(from: foods),
                          target: profile.dailyCalorieTarget)
        macros = [
            .protein: Amount(eaten: NutritionCalculator.calculateTotalProtein(from: foods), target: profile.proteinTarget),
            .carbs: Amount(eaten: NutritionCalculator.calculateTotalCarbs(from: foods), target: profile.carbTarget),
            .fat: Amount(eaten: NutritionCalculator.calculateTotalFat(from: foods), target: profile.fatTarget),
            .fiber: Amount(eaten: NutritionCalculator.calculateTotalFiber(from: foods), target: profile.fiberTarget)
        ]
    }

    func amount(of macro: MacroKind) -> Amount {
        macros[macro] ?? Amount(eaten: 0, target: 0)
    }
}
