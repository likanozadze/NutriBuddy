//
//  MealRows.swift
//  NutriBuddyApp
//
//  Rows of a meal's section in the food log. The list draws the card around them.
//

import SwiftUI

struct MealHeaderRow: View {
    let meal: Meal
    let calories: Int?
    /// The meal most likely to be logged next gets the main (`ink`) button.
    let isSuggested: Bool
    let onAdd: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(meal.title)
                    .font(.headline)
                    .foregroundStyle(Color.ink)
                Text(calories.map { "\($0.formatted()) kcal" } ?? "Nothing logged yet")
                    .font(.subheadline)
                    .foregroundStyle(Color.inkSecondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Spacer()
            CircleIconButton(systemImage: "plus", label: "Add to \(meal.title.lowercased())",
                             kind: isSuggested ? .primary : .soft, action: onAdd)
        }
        .padding(.leading, 20)
        .padding(.trailing, 16)
        .padding(.vertical, 14)
    }
}

struct FoodLogRow: View {
    let food: FoodEntry

    var body: some View {
        HStack(spacing: 14) {
            MacroMixRing(protein: food.proteinPer100g, carbs: food.carbsPer100g, fat: food.fatPer100g)
                .frame(width: 32, height: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(food.name)
                    .font(.callout.weight(.medium))
                    .foregroundStyle(Color.ink)
                    .lineLimit(2)
                Text("\(amount)  ·  \(Int(food.totalProtein.rounded())) g protein")
                    .font(.footnote)
                    .foregroundStyle(Color.inkSecondary)
            }
            Spacer(minLength: 8)
            Text("\(Int(food.totalCalories.rounded()).formatted()) kcal")
                .font(.callout.weight(.semibold))
                .foregroundStyle(Color.ink)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 11)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var amount: String {
        guard food.isServingMode else { return "\(Int(food.grams.rounded()).formatted()) g" }
        let count = food.servingsCount.formatted(.number.precision(.fractionLength(0...2)))
        return "\(count) \(food.servingsCount == 1 ? "serving" : "servings")"
    }
}

/// Card colour behind a food row. While the row is swiped its end is rounded and
/// it turns a little lighter, as iOS does for rows with the standard background.
struct FoodRowBackground: View {
    @State private var resting: CGRect?
    @State private var shift: CGFloat = 0

    private var isSwiped: Bool { shift > 1 }

    var body: some View {
        let radius = min(shift, 26)
        UnevenRoundedRectangle(bottomTrailingRadius: radius, topTrailingRadius: radius, style: .continuous)
            .fill(isSwiped ? Color.swipedRow : Color.card)
            .animation(.easeOut(duration: 0.2), value: isSwiped)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                // A new width means the layout changed, for example by rotating.
                if resting?.width != frame.width { resting = frame }
                shift = max(0, (resting?.minX ?? frame.minX) - frame.minX)
            }
    }
}

extension View {
    /// Lines the list's divider up with the row's text on both sides.
    func insetRowSeparator() -> some View {
        alignmentGuide(.listRowSeparatorLeading) { _ in 20 }
            .alignmentGuide(.listRowSeparatorTrailing) { $0.width - 20 }
    }
}
