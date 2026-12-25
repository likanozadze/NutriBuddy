//
//  PortionType.swift
//  NutriBuddyApp
//
//  Created by Lika Nozadze on 9/27/25.
//


import Foundation

// MARK: - Portion Type Enum
enum PortionType: String, CaseIterable, Hashable {
    case piece = "piece"
    case slice = "slice"
    case serving = "serving"
    case handful = "handful"
    case cup = "cup"
    case tablespoon = "tablespoon"
    case teaspoon = "teaspoon"
    case fluidOunce = "fluidOunce"
    case ounce = "ounce"
    case grams = "grams"
    case milliliter = "milliliter"
    case liter = "liter"
    case custom = "custom"
    
    var displayName: String {
        switch self {
        case .piece: return "Piece"
        case .slice: return "Slice"
        case .serving: return "Serving"
        case .handful: return "Handful"
        case .cup: return "Cup"
        case .tablespoon: return "Tbsp"
        case .teaspoon: return "Tsp"
        case .fluidOunce: return "Fl oz"
        case .ounce: return "Oz"
        case .grams: return "Grams"
        case .milliliter: return "mL"
        case .liter: return "Liter"
        case .custom: return "Custom"
        }
    }
    
    /// Spelled out, where there is room for it.
    var fullName: String {
        switch self {
        case .tablespoon: return "Tablespoon"
        case .teaspoon: return "Teaspoon"
        case .fluidOunce: return "Fluid ounce"
        case .ounce: return "Ounce"
        case .milliliter: return "Milliliter"
        default: return displayName
        }
    }

    var pluralName: String {
        switch self {
        case .piece: return "pieces"
        case .slice: return "slices"
        case .serving: return "servings"
        case .handful: return "handfuls"
        case .cup: return "cups"
        case .tablespoon: return "tablespoons"
        case .teaspoon: return "teaspoons"
        case .fluidOunce: return "fluid ounces"
        case .ounce: return "ounces"
        case .grams: return "grams"
        case .milliliter: return "milliliters"
        case .liter: return "liters"
        case .custom: return "custom"
        }
    }
    
    var unitLabel: String {
        switch self {
        case .piece: return "pcs"
        case .slice: return "slices"
        case .serving: return "servings"
        case .handful: return "handfuls"
        case .cup: return "cups"
        case .tablespoon: return "tbsp"
        case .teaspoon: return "tsp"
        case .fluidOunce: return "fl oz"
        case .ounce: return "oz"
        case .grams: return "g"
        case .milliliter: return "mL"
        case .liter: return "L"
        case .custom: return "g"
        }
    }
    
    func gramsEquivalent(forFoodNamed name: String) -> Double {
        let foodName = name.lowercased()
        
        switch self {
        case .piece:
            if foodName.contains("egg") { return 50 }
            if foodName.contains("apple") { return 180 }
            if foodName.contains("banana") { return 120 }
            if foodName.contains("orange") { return 150 }
            if foodName.contains("chocolate") || foodName.contains("bar") { return 40 }
            if foodName.contains("cookie") { return 30 }
            return 100
            
        case .slice:
            if foodName.contains("bread") { return 25 }
            if foodName.contains("pizza") { return 80 }
            if foodName.contains("cheese") { return 20 }
            return 30
            
        case .serving:
            if foodName.contains("meat") || foodName.contains("chicken") ||
                foodName.contains("beef") || foodName.contains("fish") { return 85 }
            return 100
            
        case .handful:
            if foodName.contains("nuts") || foodName.contains("chips") { return 30 }
            return 25
            
        case .cup: return 240
        case .tablespoon: return 15
        case .teaspoon: return 5
        case .fluidOunce: return 30
        case .ounce: return 28
        case .grams: return 1
        case .milliliter: return 1
        case .liter: return 1000
        case .custom: return 1
        }
    }
}
