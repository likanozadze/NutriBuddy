//
//  DayCards.swift
//  NutriBuddyApp
//
//  The calorie and steps cards at the top of the food log.
//

import SwiftUI

struct CaloriesCard: View {
    let day: DayNutrition

    @ScaledMetric(relativeTo: .largeTitle) private var numberSize: CGFloat = 52
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(day.calories.isOver ? "Calories over" : "Calories left")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color.inkSecondary)
                    Text(day.calories.difference, format: .number)
                        .font(.system(size: numberSize, weight: .semibold))
                        .foregroundStyle(Color.ink)
                        .contentTransition(.numericText())
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        // Without this the row squeezes the number instead of growing.
                        .fixedSize(horizontal: false, vertical: true)
                    Text("\(day.calories.eaten.formatted()) eaten of \(day.calories.target.formatted())")
                        .font(.subheadline)
                        .foregroundStyle(Color.inkSecondary)
                }
                .accessibilityElement(children: .combine)
                Spacer(minLength: 12)
                ProgressDial(progress: day.calories.progress, color: .ink, lineWidth: 11, showsKnob: true) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 17))
                        .foregroundStyle(Color.onInk)
                        .frame(width: 40, height: 40)
                        .background(Color.ink, in: Circle())
                }
                .frame(width: 98, height: 98)
                .padding(8)
            }
            .padding(.horizontal, 20)

            Rectangle()
                .fill(Color.hairline)
                .frame(height: 1)
                .padding(.horizontal, 20)

            Grid(horizontalSpacing: 6, verticalSpacing: 6) {
                ForEach(macroRows, id: \.self) { row in
                    GridRow {
                        ForEach(row) { macro in
                            MacroTile(macro: macro, amount: day.amount(of: macro))
                        }
                    }
                }
            }
            .padding(.horizontal, 12)
        }
        .padding(.top, 20)
        .padding(.bottom, 14)
        .lilacCard(cornerRadius: 28)
    }

    /// Two per row at the largest text sizes, where four would be cut off.
    private var macroRows: [[MacroKind]] {
        dynamicTypeSize >= .xxLarge ? [[.protein, .carbs], [.fat, .fiber]] : [MacroKind.allCases]
    }
}

private struct MacroTile: View {
    let macro: MacroKind
    let amount: DayNutrition.Amount

    var body: some View {
        VStack(spacing: 0) {
            Text("\(amount.difference) g")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text("\(macro.name) \(amount.isOver ? "over" : "left")")
                .font(.footnote.weight(.medium))
                .foregroundStyle(Color.inkSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            ProgressDial(progress: amount.progress, color: macro.color) {
                Image(systemName: macro.icon)
                    .font(.system(size: 14))
                    .foregroundStyle(macro.color)
            }
            .frame(width: 46, height: 46)
            .padding(.top, 16)
        }
        .padding(.top, 12)
        .padding(.bottom, 12)
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity)
        .background(Color.tile, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(macro.name)
        .accessibilityValue("\(amount.difference) grams \(amount.isOver ? "over" : "left"), \(amount.eaten) of \(amount.target) eaten")
    }
}

struct StepsCard: View {
    let steps: Int
    let goal: Int

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "figure.walk")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(Color.violet)
                .frame(width: 44, height: 44)
                .background(Color.violetSoft, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text("\(steps.formatted()) steps")
                    .font(.headline)
                    .foregroundStyle(Color.ink)
                Text("of \(goal.formatted())")
                    .font(.subheadline)
                    .foregroundStyle(Color.inkSecondary)
            }
            Spacer(minLength: 8)
            ProgressDial(progress: Double(steps) / Double(max(goal, 1)), color: .violet, lineWidth: 5) {}
                .frame(width: 34, height: 34)
        }
        .padding(16)
        .lilacCard()
        .accessibilityElement(children: .combine)
    }
}
