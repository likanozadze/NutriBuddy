//
//  GoalControls.swift
//  NutriBuddyApp
//
//  Goal pieces shared by onboarding and Profile.
//

import SwiftUI

/// Kilograms to lose or gain each week.
struct PaceButtons: View {
    @Binding var pace: Double

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // Two rows of two when very large text needs the width.
        let perRow = dynamicTypeSize.isAccessibilitySize ? 2 : 4
        VStack(spacing: 8) {
            ForEach(Array(stride(from: 0, to: WeightGoal.paces.count, by: perRow)), id: \.self) { start in
                HStack(spacing: 8) {
                    ForEach(WeightGoal.paces[start..<min(start + perRow, WeightGoal.paces.count)], id: \.self, content: button)
                }
            }
        }
    }

    private func button(_ value: Double) -> some View {
        let isSelected = pace == value
        return Button { pace = value } label: {
            Text("\(value.formatted(.number.precision(.fractionLength(0...2)))) kg")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isSelected ? .white : Color.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(isSelected ? Color.violetFill : Color.card, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Shown when the daily target is lower than most people can keep up.
struct LowTargetWarning: View {
    let isLosing: Bool

    var body: some View {
        Label("Below \(OnboardingViewModel.lowestSafeCalories.formatted()) kcal is hard to sustain.\(isLosing ? " Consider a slower pace." : "")",
              systemImage: "exclamationmark.triangle")
            .font(.footnote)
            .foregroundStyle(Color.warningText)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.warningBackground, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
