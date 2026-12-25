//
//  AddFoodCards.swift
//  NutriBuddyApp
//
//  Pieces shared by the Add food screens.
//

import SwiftUI
import SwiftData

/// Shows which meal the food goes to, and changes it.
struct MealMenu: View {
    @Binding var meal: Meal

    var body: some View {
        Menu {
            Picker("Meal", selection: $meal) {
                ForEach(Meal.allCases) { Text($0.title).tag($0) }
            }
        } label: {
            HStack(spacing: 5) {
                Text(meal.title)
                    .font(.subheadline.weight(.semibold))
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
            }
            .foregroundStyle(Color.ink)
            .fixedSize()
        }
        .accessibilityLabel("Meal")
        .accessibilityValue(meal.title)
    }
}

/// How the day's calories stand. Violet marks the food being added.
struct CaloriesLeftCard: View {
    enum Highlight {
        /// Already logged, so part of what has been eaten.
        case added(Double)
        /// Not logged yet, so it comes on top.
        case adding(Double)
    }

    let date: Date
    let highlight: Highlight

    @Query private var allFoods: [FoodEntry]
    @Query private var profiles: [UserProfile]

    var body: some View {
        if let profile = profiles.first {
            let foods = NutritionCalculator.filterFoodsForDate(allFoods, date: date)
            card(eaten: NutritionCalculator.calculateTotalCalories(from: foods),
                 target: Double(Int(profile.dailyCalorieTarget)))
        }
    }

    private func card(eaten: Double, target: Double) -> some View {
        let (before, food) = split(eaten)
        let left = Int(target) - Int((before + food).rounded())

        return VStack(alignment: .leading, spacing: 10) {
            Text("\(abs(left).formatted()) kcal \(left < 0 ? "over" : "left") \(suffix)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.ink)
                .contentTransition(.numericText())
            GeometryReader { proxy in
                let scale = proxy.size.width / max(target, before + food, 1)
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.track)
                    Capsule().fill(Color.violetMedium)
                        .frame(width: (before + food) * scale)
                        .opacity(food > 0 ? 1 : 0)
                    Capsule().fill(Color.ink)
                        .frame(width: before * scale)
                }
            }
            .frame(height: 6)
            .accessibilityHidden(true)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .lilacCard()
        .animation(.easeInOut(duration: 0.3), value: left)
    }

    private func split(_ eaten: Double) -> (before: Double, food: Double) {
        switch highlight {
        case .added(let calories): return (max(eaten - calories, 0), calories)
        case .adding(let calories): return (eaten, calories)
        }
    }

    private var suffix: String {
        if case .adding = highlight { return "after this" }
        return Calendar.current.isDateInToday(date) ? "today" : "on \(date.formatted(.dateTime.day().month()))"
    }
}

/// Large calorie number with the macro split underneath.
struct FoodTotalsCard: View {
    let name: String
    let subtitle: String
    let calories: Double
    let protein: Double
    let carbs: Double
    let fat: Double
    /// Nil when it isn't known.
    let fiber: Double?

    @ScaledMetric(relativeTo: .largeTitle) private var numberSize: CGFloat = 44
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color.ink)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Color.inkSecondary)
            }
            HStack {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(Int(calories.rounded()), format: .number)
                        .font(.system(size: numberSize, weight: .semibold))
                        .foregroundStyle(Color.ink)
                        .contentTransition(.numericText())
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("kcal")
                        .font(.body)
                        .foregroundStyle(Color.inkSecondary)
                }
                .accessibilityElement(children: .combine)
                Spacer()
                MacroMixRing(protein: protein, carbs: carbs, fat: fat, lineWidth: 11)
                    .frame(width: 72, height: 72)
            }
            let tiles = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 6)) : AnyLayout(HStackLayout(spacing: 6))
            tiles {
                MacroGramsTile(macro: .protein, grams: Int(protein.rounded()))
                MacroGramsTile(macro: .carbs, grams: Int(carbs.rounded()))
                MacroGramsTile(macro: .fat, grams: Int(fat.rounded()))
                MacroGramsTile(macro: .fiber, grams: fiber.map { Int($0.rounded()) })
            }
        }
        .padding(18)
        .lilacCard()
    }
}

/// One food in the list. Tapping the card opens the amount screen.
struct FoodPickCard: View {
    enum Style { case recent, searchResult }

    let pick: FoodPick
    let style: Style
    var justAdded = false
    let onOpen: () -> Void
    var onQuickAdd: () -> Void = {}

    var body: some View {
        HStack(spacing: 4) {
            Button(action: onOpen) {
                HStack(spacing: 12) {
                    MacroMixRing(protein: pick.proteinPer100g, carbs: pick.carbsPer100g, fat: pick.fatPer100g, lineWidth: 8)
                        .frame(width: 40, height: 40)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(pick.name)
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(Color.ink)
                            .lineLimit(2)
                        Text(detail)
                            .font(.subheadline)
                            .foregroundStyle(Color.inkSecondary)
                        macros
                            .accessibilityLabel(macroValues.map { "\($0.grams) grams \($0.kind.name.lowercased())" }.joined(separator: ", "))
                            .font(.caption)
                            .foregroundStyle(Color.inkSecondary)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    if style == .searchResult {
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Color.inkSecondary)
                            .padding(.trailing, 6)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Choose an amount")

            if style == .recent {
                CircleIconButton(systemImage: justAdded ? "checkmark" : "plus",
                                 label: justAdded ? "\(pick.name) added" : "Add \(pick.name), \(detail)",
                                 kind: justAdded ? .added : .primary, action: onQuickAdd)
                    // Ignores taps without the faded look of a disabled button.
                    .allowsHitTesting(!justAdded)
            }
        }
        .padding(14)
        .lilacCard()
        .overlay {
            if justAdded {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Color.violet, lineWidth: 1.5)
            }
        }
    }

    private var detail: String {
        guard style == .recent else {
            return [kcal(pick.caloriesPer100g), pick.brand].compactMap { $0 }.joined(separator: "  ·  ")
        }
        return "\(pick.amountText)  ·  \(kcal(pick.amount(pick.caloriesPer100g)))"
    }

    private var macroValues: [(kind: MacroKind, grams: Int)] {
        [(MacroKind.protein, pick.proteinPer100g), (.carbs, pick.carbsPer100g), (.fat, pick.fatPer100g)]
            .map { ($0, Int((style == .recent ? pick.amount($1) : $1).rounded())) }
    }

    private var macros: Text {
        macroValues.reduce(Text(verbatim: "")) { text, item in
            // Non-breaking spaces keep each dot with its label when the line wraps.
            Text("\(text)\(Text(verbatim: "●").foregroundStyle(item.kind.color))\u{00A0}\(item.grams)\u{00A0}g\u{00A0}\(item.kind.name.lowercased())  ")
        }
    }

    private func kcal(_ value: Double) -> String { "\(Int(value.rounded()).formatted()) kcal" }
}

extension FoodPick {
    var amountText: String {
        guard let servings else { return "\(Int(suggestedGrams.rounded()).formatted()) g" }
        return "\(servings.formatted(.number.precision(.fractionLength(0...2)))) \(servings == 1 ? "serving" : "servings")"
    }
}

/// Confirms a food was added and offers Undo for a few seconds.
struct AddedToast: View {
    let added: AddFoodViewModel.AddedFood
    let onUndo: () -> Void
    let onExpire: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark")
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Color.violetFill, in: Circle())
                .accessibilityHidden(true)
            Text("\(added.name) added to \(added.entry.meal.title.lowercased())")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white)
                .lineLimit(2)
            Spacer(minLength: 8)
            Button("Undo", action: onUndo)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.toastAction)
                .frame(minWidth: 44, minHeight: 44)
        }
        .padding(.leading, 16)
        .padding(.trailing, 12)
        .padding(.vertical, 5)
        .background(Color.toast, in: RoundedRectangle(cornerRadius: 27, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .task(id: added.id) {
            AccessibilityNotification.Announcement("\(added.name) added").post()
            do {
                try await Task.sleep(for: .seconds(6))
                onExpire()
            } catch {}
        }
    }
}
