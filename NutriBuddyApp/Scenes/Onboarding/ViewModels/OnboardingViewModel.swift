//
//  OnboardingViewModel.swift
//  NutriBuddyApp
//
//  Created by Lika Nozadze on 8/27/25.
//

import Foundation
import SwiftData
import SwiftUI

enum OnboardingStep: Int, CaseIterable {
    case welcome, body, activity, goal, plan, health

    /// Position in the three question steps (body, activity, goal), or nil.
    var questionNumber: Int? {
        switch self {
        case .body: return 1
        case .activity: return 2
        case .goal: return 3
        default: return nil
        }
    }
}

enum MeasurementSystem: String, CaseIterable {
    case metric = "Metric"
    case imperial = "Imperial"
}

@MainActor
final class OnboardingViewModel: ObservableObject {

    // MARK: - Navigation
    @Published var step: OnboardingStep = .welcome
    @Published var errorMessage: String?

    // MARK: - Answers (always stored in metric)
    @Published var gender: Gender = .female
    @Published var age = 28
    @Published var heightCm = 170
    /// Kept as a decimal so pounds survive the round trip through kilograms.
    @Published var weightKg = 65.0
    @Published var units: MeasurementSystem = .metric
    @Published var activity: ActivityLevel = .moderate
    @Published var direction: GoalDirection = .lose
    @Published var pace: Double = 0.5

    static let ageRange = 13...100
    static let heightRangeCm = 120...230
    static let weightRangeKg = 30...250
    static let lowestSafeCalories = 1200

    // MARK: - Derived values

    var goal: WeightGoal {
        WeightGoal(direction: direction, kgPerWeek: pace)
    }

    /// An unsaved profile used only to run the same maths the app uses later.
    var preview: UserProfile {
        UserProfile(
            age: age,
            weight: weightKg,
            height: heightCm,
            gender: gender,
            activityLevel: activity,
            goal: goal
        )
    }

    var maintenanceCalories: Int {
        let profile = preview
        return Int(profile.bmr * profile.activityLevel.multiplier)
    }

    var dailyCalories: Int {
        // Cut, not rounded, to match the Food screen's "Goal" number.
        Int(preview.dailyCalorieTarget)
    }

    var isBelowSafeMinimum: Bool {
        dailyCalories < Self.lowestSafeCalories
    }

    var goalSummary: String {
        switch direction {
        case .maintain: return "Maintain weight · \(activity.title)"
        case .lose, .gain:
            return "\(direction.rawValue) \(Self.format(pace)) kg a week · \(activity.title)"
        }
    }

    static func format(_ kg: Double) -> String {
        kg.formatted(.number.precision(.fractionLength(0...2)))
    }

    // MARK: - Imperial helpers

    var heightInches: Int {
        get { Int((Double(heightCm) / 2.54).rounded()) }
        set { heightCm = Int((Double(newValue) * 2.54).rounded()) }
    }

    var weightKgWhole: Int {
        get { Int(weightKg.rounded()) }
        set { weightKg = Double(newValue) }
    }

    var weightPounds: Int {
        get { Int((weightKg / 0.45359237).rounded()) }
        set { weightKg = Double(newValue) * 0.45359237 }
    }

    var heightText: (value: String, unit: String) {
        switch units {
        case .metric: return ("\(heightCm)", "cm")
        case .imperial: return ("\(heightInches / 12)′ \(heightInches % 12)″", "")
        }
    }

    var weightText: (value: String, unit: String) {
        switch units {
        case .metric: return ("\(weightKgWhole)", "kg")
        case .imperial: return ("\(weightPounds)", "lb")
        }
    }

    // MARK: - Navigation

    func next() {
        guard let next = OnboardingStep(rawValue: step.rawValue + 1) else { return }
        step = next
    }

    func back() {
        guard let previous = OnboardingStep(rawValue: step.rawValue - 1) else { return }
        step = previous
    }

    func go(to target: OnboardingStep) {
        step = target
    }

    // MARK: - Saving

    func saveProfile(context: ModelContext) -> Bool {
        context.insert(preview)
        do {
            try context.save()
            return true
        } catch {
            errorMessage = "Couldn't save your profile: \(error.localizedDescription)"
            return false
        }
    }
}
