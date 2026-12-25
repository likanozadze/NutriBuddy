//
//  AddFoodViewModel.swift
//  NutriBuddyApp
//
//  Created by Lika Nozadze on 8/27/25.

import SwiftUI
import SwiftData
import AVFoundation

@MainActor
final class AddFoodViewModel: ObservableObject {
    /// The food that was just added, so the screen can confirm it and offer Undo.
    struct AddedFood: Identifiable {
        let id = UUID()
        let entry: FoodEntry
        let name: String
        let calories: Double
        let pickID: String?
    }

    /// Packaged foods come from the internet, so they arrive later or not at all.
    enum PackagedState { case searching, loaded, offline, failed }

    @Published var meal: Meal
    @Published var lastAdded: AddedFood?

    // Search
    @Published private(set) var recents: [FoodPick] = []
    @Published private(set) var basicResults: [FoodPick] = []
    @Published private(set) var packagedResults: [FoodPick] = []
    @Published private(set) var packagedState = PackagedState.searching

    // Barcode
    @Published var showingScanner = false
    @Published var showingCameraDenied = false

    let selectedDate: Date
    private let context: ModelContext
    private let foodSearchService = FoodSearchService()

    init(selectedDate: Date, meal: Meal, context: ModelContext) {
        self.selectedDate = selectedDate
        self.meal = meal
        self.context = context
    }

    // MARK: - Search

    func loadRecents() {
        do {
            recents = FoodPick.recents(from: try context.fetch(FetchDescriptor<FoodEntry>()))
        } catch {
            print("Failed to load recent foods: \(error)")
        }
    }

    /// Shows basic foods at once, then packaged foods after a short pause in
    /// typing. Run it from a task that is cancelled when the text changes.
    func search(_ text: String) async {
        packagedResults = []
        packagedState = .searching
        let basic = await BasicFoodStore.shared.search(text)
        guard !Task.isCancelled else { return }
        basicResults = basic.map { FoodPick($0) }
        guard !text.isEmpty else { return }

        try? await Task.sleep(for: .milliseconds(500))
        guard !Task.isCancelled else { return }
        await searchPackaged(text)
    }

    /// Also used by the "Try again" button.
    func searchPackaged(_ text: String) async {
        packagedState = .searching
        do {
            let foods = try await foodSearchService.searchPackagedFoods(query: text)
            guard !Task.isCancelled else { return }
            packagedResults = foods.map { FoodPick($0) }
            packagedState = .loaded
        } catch {
            guard !Task.isCancelled else { return }
            packagedState = error as? FoodSearchService.SearchError == .offline ? .offline : .failed
        }
    }

    // MARK: - Adding

    func add(_ pick: FoodPick, grams: Double) {
        save(FoodEntry(
            name: pick.name,
            caloriesPer100g: pick.caloriesPer100g,
            proteinPer100g: pick.proteinPer100g,
            carbsPer100g: pick.carbsPer100g,
            fatPer100g: pick.fatPer100g,
            fiberPer100g: pick.fiberPer100g,
            sugarPer100g: pick.sugarPer100g,
            grams: grams,
            date: selectedDate,
            inputMode: (pick.servingSize == nil ? NutritionInputMode.grams : .servings).rawValue,
            servingSize: pick.servingSize,
            meal: meal
        ), pickID: pick.id)
    }

    func add(_ food: ManualFood) {
        save(FoodEntry(
            name: food.trimmedName,
            caloriesPer100g: ManualFood.number(food.calories) ?? 0,
            proteinPer100g: ManualFood.number(food.protein) ?? 0,
            carbsPer100g: ManualFood.number(food.carbs) ?? 0,
            fatPer100g: ManualFood.number(food.fat) ?? 0,
            fiberPer100g: ManualFood.number(food.fiber) ?? 0,
            sugarPer100g: ManualFood.number(food.sugar) ?? 0,
            grams: food.grams,
            date: selectedDate,
            inputMode: food.mode.rawValue,
            servingSize: food.mode == .servings ? 100 : nil,
            meal: meal
        ))
    }

    func undoLastAdded() {
        guard let added = lastAdded else { return }
        context.delete(added.entry)
        lastAdded = nil
        do {
            try context.save()
        } catch {
            print("Failed to undo: \(error)")
        }
    }

    private func save(_ entry: FoodEntry, pickID: String? = nil) {
        context.insert(entry)
        do {
            try context.save()
        } catch {
            print("Failed to save food: \(error)")
        }
        lastAdded = AddedFood(entry: entry, name: entry.name, calories: entry.totalCalories, pickID: pickID)
    }

    // MARK: - Barcode

    func scanTapped() {
        Task {
            // Shows the system prompt the first time; afterwards it answers at once.
            if await AVCaptureDevice.requestAccess(for: .video) {
                showingScanner = true
            } else {
                showingCameraDenied = true
            }
        }
    }
}
