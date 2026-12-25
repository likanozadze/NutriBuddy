//
//  FoodAmountView.swift
//  NutriBuddyApp
//

import SwiftUI

/// Choose how much of a food to add, or change it for one already logged.
struct FoodAmountView: View {
    enum Purpose {
        /// Adding to this day.
        case add(Date)
        case edit
    }

    let pick: FoodPick
    let purpose: Purpose
    @Binding var meal: Meal
    let onSave: (Double) -> Void

    @State private var unit: PortionType
    @State private var amountText: String
    @State private var showingUnits = false
    @FocusState private var amountFocused: Bool
    @ScaledMetric(relativeTo: .largeTitle) private var numberSize: CGFloat = 46
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(pick: FoodPick, purpose: Purpose, meal: Binding<Meal>, onSave: @escaping (Double) -> Void) {
        self.pick = pick
        self.purpose = purpose
        _meal = meal
        self.onSave = onSave
        _unit = State(initialValue: Self.startingUnit(for: pick))
        _amountText = State(initialValue: Self.startingAmount(for: pick))
    }

    private var amount: Double { ManualFood.number(amountText) ?? 0 }

    private var gramsPerUnit: Double {
        // Foods entered by the serving know their own serving size.
        if unit == .serving, let servingSize = pick.servingSize { return servingSize }
        return unit.gramsEquivalent(forFoodNamed: pick.name)
    }

    private var grams: Double {
        // The field shows a rounded number, so an untouched amount keeps its exact weight.
        if unit == Self.startingUnit(for: pick) && amountText == Self.startingAmount(for: pick) { return pick.suggestedGrams }
        return amount * gramsPerUnit
    }

    private var calories: Double { total(pick.caloriesPer100g) }

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                FoodTotalsCard(name: pick.name, subtitle: subtitle, calories: calories,
                               protein: total(pick.proteinPer100g), carbs: total(pick.carbsPer100g), fat: total(pick.fatPer100g),
                               fiber: pick.hasFiber ? total(pick.fiberPer100g) : nil)
                amountCard
                if case .add(let date) = purpose {
                    CaloriesLeftCard(date: date, highlight: .adding(calories))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .scrollDismissesKeyboard(.interactively)
        .background { LilacBackground() }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            switch purpose {
            case .add:
                AddFoodButton(calories: calories, isReady: grams > 0) { onSave(grams) }
            case .edit:
                BottomButton(title: "Save changes", isReady: grams > 0) { onSave(grams) }
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { MealMenu(meal: $meal) }
        }
        .sheet(isPresented: $showingUnits) {
            UnitPickerView(foodName: pick.name, selected: unit) { newUnit in
                if newUnit != unit { change(to: newUnit) }
                showingUnits = false
            }
        }
    }

    private var title: String {
        if case .edit = purpose { return "Edit food" }
        return "Add food"
    }

    private var subtitle: String {
        let basis = pick.servingSize == nil ? "per 100 g" : "per serving"
        var kcal = "\(Int(pick.caloriesPer100g.rounded()).formatted()) kcal \(basis)"
        if let brand = pick.brand, !brand.isEmpty { kcal = "\(brand) · \(kcal)" }
        guard pick.timesUsed > 0 else { return kcal }
        return "\(kcal) · Used \(pick.timesUsed == 1 ? "once" : "\(pick.timesUsed) times")"
    }

    // MARK: - Amount

    private var amountCard: some View {
        VStack(spacing: 18) {
            let header = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout())
            header {
                Text("How much?")
                    .font(.headline)
                    .foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                unitButton
            }
            HStack {
                CircleIconButton(systemImage: "minus", label: "Less", kind: .soft, size: 50) { step(-1) }
                Spacer(minLength: 8)
                VStack(spacing: 0) {
                    let number = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 5))
                    number {
                        TextField("0", text: $amountText)
                            .font(.system(size: min(numberSize, 64), weight: .semibold))
                            .foregroundStyle(Color.ink)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.center)
                            .focused($amountFocused)
                            .fixedSize()
                            .accessibilityLabel("Amount in \(unit.pluralName)")
                        Text(unit.unitLabel(for: amount))
                            .font(.body)
                            .foregroundStyle(Color.inkSecondary)
                    }
                    if gramsPerUnit != 1 && pick.servingSize == nil {
                        Text("about \(Int(grams.rounded()).formatted()) g")
                            .font(.footnote)
                            .foregroundStyle(Color.inkSecondary)
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture { amountFocused = true }
                Spacer(minLength: 8)
                CircleIconButton(systemImage: "plus", label: "More", kind: .soft, size: 50) { step(1) }
            }
            // Two rows of two when very large text needs the width.
            let perRow = dynamicTypeSize.isAccessibilitySize ? 2 : 4
            VStack(spacing: 6) {
                ForEach(Array(stride(from: 0, to: quickAmounts.count, by: perRow)), id: \.self) { start in
                    HStack(spacing: 6) {
                        ForEach(quickAmounts[start..<min(start + perRow, quickAmounts.count)], id: \.self, content: quickAmountButton)
                    }
                }
            }
        }
        .padding(18)
        .lilacCard()
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { amountFocused = false }
            }
        }
    }

    @ViewBuilder
    private var unitButton: some View {
        if pick.servingSize == nil {
            Button {
                amountFocused = false
                showingUnits = true
            } label: {
                HStack(spacing: 6) {
                    Text(unit.displayName).font(.subheadline.weight(.semibold))
                        .lineLimit(1).minimumScaleFactor(0.6)
                    Image(systemName: "chevron.down").font(.caption2.weight(.bold))
                }
                .foregroundStyle(Color.violet)
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .background(Color.violetSoft, in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Unit")
            .accessibilityValue(unit.fullName)
        } else {
            // Foods entered by the serving have no known weight, so there is nothing to choose.
            Text("Servings")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.inkSecondary)
                .frame(minHeight: 44)
        }
    }

    private func quickAmountButton(_ value: Double) -> some View {
        let isSelected = abs(amount - value) < 0.001
        return Button {
            amountText = Self.format(value)
            amountFocused = false
        } label: {
            Text(unit == .grams || unit == .milliliter ? "\(Self.format(value)) \(unit.unitLabel)" : Self.format(value))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isSelected ? .white : Color.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(isSelected ? Color.violetFill : Color.tile, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var quickAmounts: [Double] {
        switch unit {
        case .grams: return [50, 100, 150, 200]
        case .milliliter: return [100, 200, 250, 500]
        default: return [0.5, 1, 1.5, 2]
        }
    }

    private func change(to newUnit: PortionType) {
        unit = newUnit
        switch newUnit {
        case .grams: amountText = Self.format(pick.suggestedGrams)
        case .milliliter: amountText = "250"
        default: amountText = "1"
        }
    }

    private func step(_ direction: Double) {
        let size: Double
        switch unit {
        case .grams: size = 10
        case .milliliter: size = 50
        default: size = 0.5
        }
        // Stops at the smallest step, never at zero.
        amountText = Self.format(max(amount + direction * size, min(amount, size)))
    }

    private func total(_ per100g: Double) -> Double { per100g * grams / 100 }

    private static func startingUnit(for pick: FoodPick) -> PortionType {
        if pick.servingSize != nil { return .serving }
        return pick.pieces == nil ? .grams : .piece
    }
    private static func startingAmount(for pick: FoodPick) -> String { format(pick.servings ?? pick.pieces ?? pick.suggestedGrams) }

    private static func format(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...2)).grouping(.never))
    }
}

/// The main button at the bottom of the add screens.
struct AddFoodButton: View {
    let calories: Double
    let isReady: Bool
    let action: () -> Void

    var body: some View {
        BottomButton(title: isReady ? "Add \(Int(calories.rounded()).formatted()) kcal" : "Add food",
                     isReady: isReady, action: action)
    }
}

/// Main action pinned to the bottom, with the page fading out behind it.
struct BottomButton: View {
    let title: String
    let isReady: Bool
    let action: () -> Void

    var body: some View {
        Button(title, action: action)
            .buttonStyle(LilacPrimaryButtonStyle())
            .disabled(!isReady)
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background {
                LinearGradient(colors: [.screenBackground.opacity(0), .screenBackground], startPoint: .top, endPoint: .center)
                    .ignoresSafeArea()
            }
    }
}
