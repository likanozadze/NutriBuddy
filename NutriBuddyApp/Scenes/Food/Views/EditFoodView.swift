//
//  EditFoodView.swift
//  NutriBuddyApp
//
//  Created by Lika Nozadze on 8/24/25.
//

import SwiftUI
import SwiftData

/// Change how much of a logged food was eaten, or which meal it belongs to.
struct EditFoodView: View {
    let food: FoodEntry

    @State private var meal: Meal
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    init(food: FoodEntry) {
        self.food = food
        _meal = State(initialValue: food.meal)
    }

    var body: some View {
        FoodAmountView(pick: FoodPick(food), purpose: .edit, meal: $meal, onSave: save)
    }

    private func save(grams: Double) {
        food.grams = grams
        food.meal = meal
        do {
            try context.save()
            dismiss()
        } catch {
            print("Failed to update food: \(error)")
        }
    }
}
