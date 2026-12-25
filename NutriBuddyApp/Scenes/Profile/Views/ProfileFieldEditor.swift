//
//  ProfileFieldEditor.swift
//  NutriBuddyApp
//

import SwiftUI
import HealthKit

/// One row on the Profile screen.
enum ProfileField: String, Identifiable {
    case goal, activity, steps, weight, height, age, sex

    var id: Self { self }

    var title: String {
        switch self {
        case .goal: return "Weight goal"
        case .activity: return "Activity"
        case .steps: return "Step goal"
        case .weight: return "Weight"
        case .height: return "Height"
        case .age: return "Age"
        case .sex: return "Sex for the formula"
        }
    }

    func value(in draft: ProfileDraft) -> String {
        switch self {
        case .goal: return draft.goalText
        case .activity: return draft.activity.title
        case .steps: return draft.stepGoalText
        case .weight: return draft.weightText
        case .height: return draft.heightText
        case .age: return "\(draft.age)"
        case .sex: return draft.gender.rawValue
        }
    }
}

/// Sheet that changes one answer and shows what it does to the daily target.
struct ProfileFieldEditor: View {
    let field: ProfileField
    @Binding var draft: ProfileDraft

    /// Kept while "Maintain" is chosen, so switching back finds the same pace.
    @State private var pace: Double
    @State private var contentHeight: CGFloat = 320
    @State private var footerHeight: CGFloat = 110
    @State private var healthRequest = HealthRequest.none
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var healthKitManager: HealthKitManager

    private enum HealthRequest { case none, asking, finished }

    init(field: ProfileField, draft: Binding<ProfileDraft>) {
        self.field = field
        _draft = draft
        let goal = draft.wrappedValue.goal
        _pace = State(initialValue: goal == .maintain ? 0.5 : goal.kgPerWeek)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(field.title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color.ink)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.horizontal, 4)
                editor
            }
            .padding(.horizontal, 16)
            .padding(.top, 30)
            .padding(.bottom, 8)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            footer.onGeometryChange(for: CGFloat.self) { $0.size.height } action: { footerHeight = $0 }
        }
        // As tall as its content; very large text scrolls.
        .presentationDetents([.height(contentHeight + footerHeight)])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.screenBackground)
        .presentationCornerRadius(36)
    }

    private var footer: some View {
        VStack(spacing: 12) {
            Text(field == .steps ? "Steps don't change your calorie target."
                 : "Daily target: \(draft.dailyCalories.formatted()) kcal")
                .font(.subheadline)
                .foregroundStyle(Color.inkSecondary)
                .multilineTextAlignment(.center)
                .contentTransition(.numericText())
            if field != .steps && draft.dailyCalories < OnboardingViewModel.lowestSafeCalories {
                LowTargetWarning(isLosing: draft.goal.isWeightLoss)
            }
            Button("Done") { dismiss() }
                .buttonStyle(LilacPrimaryButtonStyle())
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .background(Color.screenBackground)
    }

    @ViewBuilder
    private var editor: some View {
        switch field {
        case .goal: goalEditor
        case .activity: activityEditor
        case .steps: stepsEditor
        case .weight: weightEditor
        case .height: wheel("Height", selection: $draft.height, range: OnboardingViewModel.heightRangeCm) { "\($0) cm" }
        case .age: wheel("Age", selection: $draft.age, range: OnboardingViewModel.ageRange) { "\($0) years" }
        case .sex: LilacSegments(label: field.title, options: Gender.allCases, selection: $draft.gender) { $0.rawValue }
        }
    }

    // MARK: - Goal

    @ViewBuilder
    private var goalEditor: some View {
        LilacSegments(label: field.title, options: GoalDirection.allCases, selection: Binding(
            get: { draft.goal.direction },
            set: { draft.goal = WeightGoal(direction: $0, kgPerWeek: pace) }
        )) { $0.rawValue }

        if draft.goal != .maintain {
            Text("Pace per week")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color.inkSecondary)
                .padding(.horizontal, 4)
            PaceButtons(pace: Binding(
                get: { draft.goal.kgPerWeek },
                set: {
                    pace = $0
                    draft.goal = WeightGoal(direction: draft.goal.direction, kgPerWeek: $0)
                }
            ))
        }
    }

    // MARK: - Activity

    private var activityEditor: some View {
        VStack(spacing: 8) {
            ForEach(ActivityLevel.allCases, id: \.self) { level in
                LilacOptionCard(title: level.title, detail: level.detail, systemImage: level.symbol,
                                isSelected: draft.activity == level) { draft.activity = level }
            }
        }
    }

    // MARK: - Steps

    @ViewBuilder
    private var stepsEditor: some View {
        Picker(field.title, selection: $draft.stepGoal) {
            ForEach(Array(stride(from: 1_000, through: 30_000, by: 500)), id: \.self) {
                Text("\($0.formatted()) steps").tag($0)
            }
        }
        .pickerStyle(.wheel)
        .frame(height: 190)
        .lilacCard()

        if let healthNote {
            Text(healthNote)
                .font(.footnote)
                .foregroundStyle(Color.inkSecondary)
                .padding(.horizontal, 4)
        }
        if !healthKitManager.isAuthorized && HKHealthStore.isHealthDataAvailable() {
            Button(action: connectHealth) {
                Label("Connect Apple Health", systemImage: "heart.fill")
                    .font(.headline)
                    .foregroundStyle(Color.violet)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(Color.violetSoft, in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(healthRequest == .asking)
        }
    }

    private var healthNote: String? {
        switch (healthKitManager.isAuthorized, healthRequest) {
        case (false, .finished):
            return "Apple Health couldn't be connected. Please try again."
        case (false, _):
            return "Apple Health isn't connected, so your steps aren't shown on the Food log."
        case (true, .finished):
            // iOS never says whether reading steps was allowed.
            return "Your steps now have a place on the Food log. If they stay at 0, allow Steps for NutriBuddy in the Health app."
        case (true, _):
            return nil
        }
    }

    private func connectHealth() {
        healthRequest = .asking
        Task {
            await healthKitManager.requestAuthorization()
            healthRequest = .finished
        }
    }

    // MARK: - Numbers

    /// Whole kilograms and tenths side by side.
    private var weightEditor: some View {
        let tenths = Int((draft.weight * 10).rounded())
        return HStack(spacing: 0) {
            Picker("Kilograms", selection: Binding(
                get: { tenths / 10 }, set: { draft.weight = Double($0 * 10 + tenths % 10) / 10 }
            )) {
                ForEach(including(tenths / 10, in: OnboardingViewModel.weightRangeKg), id: \.self) { Text("\($0)").tag($0) }
            }
            Picker("Tenths of a kilogram", selection: Binding(
                get: { tenths % 10 }, set: { draft.weight = Double(tenths / 10 * 10 + $0) / 10 }
            )) {
                ForEach(0..<10, id: \.self) { Text(verbatim: "\(Locale.current.decimalSeparator ?? ".")\($0) kg").tag($0) }
            }
        }
        .pickerStyle(.wheel)
        .frame(height: 190)
        .lilacCard()
    }

    private func wheel(_ label: String, selection: Binding<Int>, range: ClosedRange<Int>,
                       text: @escaping (Int) -> String) -> some View {
        Picker(label, selection: selection) {
            ForEach(including(selection.wrappedValue, in: range), id: \.self) { Text(text($0)).tag($0) }
        }
        .pickerStyle(.wheel)
        .frame(height: 190)
        .lilacCard()
    }

    /// Older profiles could hold any number, so the wheel always reaches the current one.
    private func including(_ value: Int, in range: ClosedRange<Int>) -> ClosedRange<Int> {
        min(range.lowerBound, value)...max(range.upperBound, value)
    }
}
