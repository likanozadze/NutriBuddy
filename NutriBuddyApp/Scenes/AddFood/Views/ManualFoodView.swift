//
//  ManualFoodView.swift
//  NutriBuddyApp
//

import SwiftUI

/// Type in a food from its label.
struct ManualFoodView: View {
    private enum Field: Hashable { case name, amount, calories, protein, carbs, fat, fiber, sugar }

    let date: Date
    @Binding var meal: Meal
    let onAdd: (ManualFood) -> Void

    @State private var food: ManualFood
    @State private var showsMore = false
    @FocusState private var focus: Field?

    init(name: String = "", date: Date, meal: Binding<Meal>, onAdd: @escaping (ManualFood) -> Void) {
        self.date = date
        _meal = meal
        self.onAdd = onAdd
        _food = State(initialValue: ManualFood(name: name))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                mainCard
                moreCard
                if food.isValid {
                    FoodTotalsCard(name: food.trimmedName, subtitle: "Total for \(amountText)",
                                   calories: food.total(\.calories), protein: food.total(\.protein),
                                   carbs: food.total(\.carbs), fat: food.total(\.fat), fiber: food.total(\.fiber))
                    CaloriesLeftCard(date: date, highlight: .adding(food.total(\.calories)))
                } else {
                    Text("Totals appear here once you add a name, amount and calories.")
                        .font(.subheadline)
                        .foregroundStyle(Color.inkSecondary)
                        .multilineTextAlignment(.center)
                        .padding(24)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .scrollDismissesKeyboard(.interactively)
        .background { LilacBackground() }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            AddFoodButton(calories: food.total(\.calories), isReady: food.isValid) { onAdd(food) }
        }
        .navigationTitle("Enter manually")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { MealMenu(meal: $meal) }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focus = nil }
            }
        }
    }

    private var amountText: String {
        let number = (ManualFood.number(food.amount) ?? 0).formatted(.number.precision(.fractionLength(0...2)))
        switch food.mode {
        case .grams: return "\(number) g"
        case .servings: return "\(number) \(number == "1" ? "serving" : "servings")"
        }
    }

    // MARK: - Cards

    private var mainCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            field("Name", text: $food.name, prompt: "For example, chicken breast", focus: .name)
            field("Amount", text: $food.amount, prompt: food.mode == .grams ? "150" : "1", focus: .amount) {
                Menu {
                    Picker("Unit", selection: $food.mode) {
                        ForEach(NutritionInputMode.allCases) { Text($0.rawValue).tag($0) }
                    }
                } label: {
                    HStack(spacing: 5) {
                        Text(food.mode.rawValue).font(.callout.weight(.semibold))
                        Image(systemName: "chevron.down").font(.caption2.weight(.bold))
                    }
                    .foregroundStyle(Color.violet)
                    .frame(minHeight: 44)
                }
                .accessibilityLabel("Unit")
                .accessibilityValue(food.mode.rawValue)
            }
            pair {
                field("Calories \(food.mode.basis)", text: $food.calories, prompt: "165", unit: "kcal", focus: .calories)
                field("Protein \(food.mode.basis)", text: $food.protein, prompt: "31", unit: "g", focus: .protein)
            }
        }
        .padding(16)
        .lilacCard()
    }

    private var moreCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Button {
                withAnimation { showsMore.toggle() }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Carbs, fat, fiber and sugar")
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(Color.ink)
                        Text("Optional, \(food.mode.basis)")
                            .font(.subheadline)
                            .foregroundStyle(Color.inkSecondary)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color.inkSecondary)
                        .rotationEffect(.degrees(showsMore ? 180 : 0))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(showsMore ? "Expanded" : "Collapsed")

            if showsMore {
                pair {
                    field("Carbs", text: $food.carbs, prompt: "0", unit: "g", focus: .carbs)
                    field("Fat", text: $food.fat, prompt: "0", unit: "g", focus: .fat)
                }
                pair {
                    field("Fiber", text: $food.fiber, prompt: "0", unit: "g", focus: .fiber)
                    field("Sugar", text: $food.sugar, prompt: "0", unit: "g", focus: .sugar)
                }
            }
        }
        .padding(16)
        .lilacCard()
    }

    // MARK: - Fields

    /// Side by side, or stacked when large text needs the width.
    private func pair<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        AdaptivePair(content: content())
    }

    private func field(_ label: String, text: Binding<String>, prompt: String, unit: String, focus: Field) -> some View {
        field(label, text: text, prompt: prompt, focus: focus) {
            Text(unit)
                .font(.callout)
                .foregroundStyle(Color.inkSecondary)
                .accessibilityHidden(true)
        }
    }

    private func field<Trailing: View>(_ label: String, text: Binding<String>, prompt: String, focus target: Field,
                                       @ViewBuilder trailing: () -> Trailing = { EmptyView() }) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(Color.inkSecondary)
                .accessibilityHidden(true)
            HStack {
                TextField(label, text: text, prompt: Text(prompt).foregroundStyle(Color.inkSecondary.opacity(0.7)))
                    .foregroundStyle(Color.ink)
                    .keyboardType(target == .name ? .default : .decimalPad)
                    .submitLabel(.next)
                    .onSubmit { focus = .amount }
                    .focused($focus, equals: target)
                    .accessibilityLabel(label)
                trailing()
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 50)
            .background(Color.tile, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(focus == target ? Color.violet : Color.track, lineWidth: focus == target ? 1.5 : 1)
            }
            .contentShape(Rectangle())
            .onTapGesture { focus = target }
        }
    }
}

private struct AdaptivePair<Content: View>: View {
    let content: Content
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize >= .xxLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14))
            : AnyLayout(HStackLayout(alignment: .bottom, spacing: 10))
        layout { content }
    }
}
