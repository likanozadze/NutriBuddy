//
//  UserProfile.swift
//  NutriBuddyApp
//
//  Created by Lika Nozadze on 8/24/25.
//

import SwiftUI
import SwiftData

@Model
final class UserProfile {
    var age: Int
    var weight: Double
    var height: Int
    var gender: Gender
    var activityLevel: ActivityLevel
    var goal: WeightGoal
    var dateCreated: Date
    /// Steps to aim for each day. Never changes the calorie target.
    /// The default also fills in profiles saved before this existed.
    var stepGoal: Int = UserProfile.defaultStepGoal

    static let defaultStepGoal = 10_000
    
    init(age: Int, weight: Double, height: Int, gender: Gender,
         activityLevel: ActivityLevel, goal: WeightGoal, stepGoal: Int = UserProfile.defaultStepGoal) {
        self.age = age
        self.weight = weight
        self.height = height
        self.gender = gender
        self.activityLevel = activityLevel
        self.goal = goal
        self.dateCreated = Date()
        self.stepGoal = stepGoal
    }
    
    var bmr: Double {
        switch gender {
        case .male:
            return (10 * weight) + (6.25 * Double(height)) - (5 * Double(age)) + 5
        case .female:
            return (10 * weight) + (6.25 * Double(height)) - (5 * Double(age)) - 161
        }
    }
    
    var dailyCalorieTarget: Double {
        let maintenanceCalories = bmr * activityLevel.multiplier
        return maintenanceCalories + goal.calorieAdjustment
    }
    
    // MARK: - Macro Targets
    
    var proteinTarget: Double {
        let baseProtein = weight * proteinMultiplier
        return baseProtein
    }
    
    /// Fat is a share of the calorie target; carbs fill whatever is left,
    /// so protein + carbs + fat always add up to `dailyCalorieTarget`.
    var fatTarget: Double {
        let fatCalories = dailyCalorieTarget * fatPercentage
        return fatCalories / 9.0
    }

    var carbTarget: Double {
        let remaining = dailyCalorieTarget - (proteinTarget * 4.0) - (fatTarget * 9.0)
        return max(remaining, 0) / 4.0
    }

    var fiberTarget: Double {
        return (dailyCalorieTarget / 1000) * 14
    }
    
    // MARK: - Private Helpers
    
    private var proteinMultiplier: Double {
        switch activityLevel {
        case .sedentary:
            return goal.isWeightLoss ? 1.6 : 1.2
        case .light:
            return goal.isWeightLoss ? 1.8 : 1.4
        case .moderate:
            return goal.isWeightLoss ? 2.0 : 1.6
        case .very, .extra:
            return goal.isWeightLoss ? 2.2 : 1.8
        }
    }
    
    private var fatPercentage: Double {
        switch goal {
        case .lose2, .lose075, .lose1, .lose025:
            return 0.35
        case .maintain:
            return 0.30
        case .gain025, .gain1, .gain075, .gain2:
            return 0.25
        }
    }
}

enum Gender: String, CaseIterable, Codable {
    case male = "Male"
    case female = "Female"
}

enum ActivityLevel: String, CaseIterable, Codable {
    case sedentary = "Sedentary (little/no exercise)"
    case light = "Lightly active (1-3 days/week)"
    case moderate = "Moderately active (3-5 days/week)"
    case very = "Very active (6-7 days/week)"
    case extra = "Super active (2x/day, intense workouts)"
    
    var multiplier: Double {
        switch self {
        case .sedentary: return 1.2
        case .light: return 1.375
        case .moderate: return 1.55
        case .very: return 1.725
        case .extra: return 1.9
        }
    }

    var title: String {
        switch self {
        case .sedentary: return "Mostly sitting"
        case .light: return "Lightly active"
        case .moderate: return "Moderately active"
        case .very: return "Very active"
        case .extra: return "Athlete"
        }
    }

    var detail: String {
        switch self {
        case .sedentary: return "Desk job, little exercise"
        case .light: return "1–3 workouts a week"
        case .moderate: return "3–5 workouts a week"
        case .very: return "6–7 workouts a week"
        case .extra: return "Twice a day, or a physical job"
        }
    }

    var symbol: String {
        switch self {
        case .sedentary: return "chair.lounge"
        case .light: return "figure.walk"
        case .moderate: return "figure.run"
        case .very: return "dumbbell"
        case .extra: return "flame"
        }
    }
}

enum GoalDirection: String, CaseIterable {
    case lose = "Lose"
    case maintain = "Maintain"
    case gain = "Gain"
}

// Raw values are stored by SwiftData: never change an existing one.
enum WeightGoal: String, CaseIterable, Codable {
    case lose2 = "Lose 1kg per week"
    case lose075 = "Lose 0.75kg per week"
    case lose1 = "Lose 0.5kg per week"
    case lose025 = "Lose 0.25kg per week"
    case maintain = "Maintain weight"
    case gain025 = "Gain 0.25kg per week"
    case gain1 = "Gain 0.5kg per week"
    case gain075 = "Gain 0.75kg per week"
    case gain2 = "Gain 1kg per week"

    /// Kilograms per week; 0 for maintain.
    var kgPerWeek: Double {
        switch self {
        case .lose2, .gain2: return 1
        case .lose075, .gain075: return 0.75
        case .lose1, .gain1: return 0.5
        case .lose025, .gain025: return 0.25
        case .maintain: return 0
        }
    }

    var direction: GoalDirection {
        switch self {
        case .lose2, .lose075, .lose1, .lose025: return .lose
        case .maintain: return .maintain
        case .gain025, .gain1, .gain075, .gain2: return .gain
        }
    }

    static let paces: [Double] = [0.25, 0.5, 0.75, 1]

    init(direction: GoalDirection, kgPerWeek: Double) {
        self = WeightGoal.allCases.first {
            $0.direction == direction && ($0.direction == .maintain || $0.kgPerWeek == kgPerWeek)
        } ?? .maintain
    }

    /// About 1,000 kcal a day per kilogram a week.
    var calorieAdjustment: Double {
        switch direction {
        case .lose: return -kgPerWeek * 1000
        case .maintain: return 0
        case .gain: return kgPerWeek * 1000
        }
    }

    var isWeightLoss: Bool {
        direction == .lose
    }
}
