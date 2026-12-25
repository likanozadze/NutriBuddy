//
//  ProfileDraft.swift
//  NutriBuddyApp
//

import Foundation

/// The profile as it is being edited, before it is saved.
struct ProfileDraft: Equatable {
    var age: Int
    var weight: Double
    var height: Int
    var gender: Gender
    var activity: ActivityLevel
    var goal: WeightGoal
    var stepGoal: Int

    init(_ profile: UserProfile) {
        age = profile.age
        weight = profile.weight
        height = profile.height
        gender = profile.gender
        activity = profile.activityLevel
        goal = profile.goal
        stepGoal = profile.stepGoal
    }

    /// Never saved. Only used to work out the targets.
    var preview: UserProfile {
        UserProfile(age: age, weight: weight, height: height, gender: gender, activityLevel: activity,
                    goal: goal, stepGoal: stepGoal)
    }

    /// Cut, not rounded, like the target on the Food log.
    var dailyCalories: Int { Int(preview.dailyCalorieTarget) }

    func apply(to profile: UserProfile) {
        profile.age = age
        profile.weight = weight
        profile.height = height
        profile.gender = gender
        profile.activityLevel = activity
        profile.goal = goal
        profile.stepGoal = stepGoal
    }

    // MARK: - Text

    var weightText: String { "\(weight.formatted(.number.precision(.fractionLength(0...1)))) kg" }
    var stepGoalText: String { "\(stepGoal.formatted()) a day" }
    var heightText: String { "\(height) cm" }

    var goalText: String {
        guard goal != .maintain else { return "Maintain weight" }
        return "\(goal.direction.rawValue) \(Self.kilograms(goal.kgPerWeek)) a week"
    }

    static func kilograms(_ value: Double) -> String {
        "\(value.formatted(.number.precision(.fractionLength(0...2)))) kg"
    }
}
