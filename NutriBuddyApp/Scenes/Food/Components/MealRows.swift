//
//  MealRows.swift
//  NutriBuddyApp
//
//  A meal card is made of separate list rows, so each food can still be
//  swiped to delete. The rows draw the matching part of the card.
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
        .background(Color.card, in: CardSlice(top: true, bottom: calories == nil))
    }
}

struct FoodLogRow: View {
    let food: FoodEntry
    let isLast: Bool
    var showsDivider = true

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
        .padding(.bottom, isLast ? 4 : 0)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(showsDivider ? Color.hairline : .clear)
                .frame(height: 1)
                .padding(.horizontal, 20)
        }
        .background(Color.card, in: CardSlice(top: false, bottom: isLast))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var amount: String {
        guard food.isServingMode else { return "\(Int(food.grams.rounded()).formatted()) g" }
        let count = food.servingsCount.formatted(.number.precision(.fractionLength(0...2)))
        return "\(count) \(food.servingsCount == 1 ? "serving" : "servings")"
    }
}

/// The top, middle or bottom of a rounded card.
private struct CardSlice: Shape {
    let top: Bool
    let bottom: Bool

    func path(in rect: CGRect) -> Path {
        UnevenRoundedRectangle(topLeadingRadius: top ? 24 : 0,
                               bottomLeadingRadius: bottom ? 24 : 0,
                               bottomTrailingRadius: bottom ? 24 : 0,
                               topTrailingRadius: top ? 24 : 0,
                               style: .continuous).path(in: rect)
    }
}
