//
//  APIFood.swift
//  NutriBuddyApp
//
//  Created by Lika Nozadze on 9/11/25.
//

import Foundation

struct APIFood: Codable, Identifiable {
    let fdcId: Int
    let description: String
    let foodNutrients: [FoodNutrient]
    let dataType: String?
    let commonNames: String?
    let additionalDescriptions: String?
    let brandName: String?
    let brandOwner: String?

    var id: Int { fdcId }
    var formattedName: String {
            description.split(separator: " ").joined(separator: " ").capitalized
        }
        
      
        var name: String {
            formattedName
        }

    var caloriesPer100g: Double { getNutrientValue(nutrientId: 1008) }
    var proteinPer100g: Double { getNutrientValue(nutrientId: 1003) }
    var carbsPer100g: Double { getNutrientValue(nutrientId: 1005) }
    var fatPer100g: Double { getNutrientValue(nutrientId: 1004) }
    var fiberPer100g: Double { getNutrientValue(nutrientId: 1079) }
    var sugarPer100g: Double { getNutrientValue(nutrientId: 2000) }

    /// The name on the package, or else the company.
    var brand: String? {
        [brandName, brandOwner].compactMap { $0?.trimmingCharacters(in: .whitespaces) }.first { !$0.isEmpty }?.capitalized
    }

    /// False when the database has no calories for this food, which is not the same as 0.
    var hasCalories: Bool { foodNutrients.contains { $0.nutrientId == 1008 } }

    var hasFiber: Bool { foodNutrients.contains { $0.nutrientId == 1079 } }

    private func getNutrientValue(nutrientId: Int) -> Double {
        foodNutrients.first { $0.nutrientId == nutrientId }?.value ?? 0
    }
}

struct FoodNutrient: Codable {
    let nutrientId: Int
    let nutrientName: String?
    let nutrientNumber: String?
    let unitName: String?
    let derivationCode: String?
    let derivationDescription: String?
    let derivationId: Int?
    let value: Double
    let foodNutrientSourceId: Int?
    let foodNutrientSourceCode: String?
    let foodNutrientSourceDescription: String?
    let rank: Int?
    let indentLevel: Int?
    let foodNutrientId: Int?
}
