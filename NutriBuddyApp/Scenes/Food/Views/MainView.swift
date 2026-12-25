//
//  MainView.swift
//  NutriBuddyApp
//
//  Created by Lika Nozadze on 8/23/25.

import SwiftUI
import SwiftData

/// The food log: one day's calories, macros, steps and meals.
struct MainView: View {
    @Binding var selectedDate: Date
    @Binding var selectedTab: AppTab
    let onAddFood: (Meal) -> Void

    @Query(sort: \FoodEntry.date) private var allFoods: [FoodEntry]
    @Query private var profiles: [UserProfile]
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var healthKitManager: HealthKitManager

    @State private var steps = 0
    @State private var foodToEdit: FoodEntry?
    @State private var showingCalendar = false

    var body: some View {
        // Worked out here from the saved data, so the cards can't fall out of date.
        let foods = NutritionCalculator.filterFoodsForDate(allFoods, date: selectedDate)

        NavigationStack {
            List {
                Section {
                    header
                        .padding(.horizontal, 4)
                        .padding(.top, 8)

                    WeekStrip(selectedDate: $selectedDate, loggedDays: loggedDays)
                        .padding(.top, 14)
                        .padding(.bottom, 16)

                    if let profile = profiles.first {
                        CaloriesCard(day: DayNutrition(foods: foods, profile: profile))
                            .padding(.bottom, 12)
                    }

                    // Apple Health is only read for today.
                    if healthKitManager.isAuthorized, Calendar.current.isDateInToday(selectedDate),
                       let profile = profiles.first {
                        StepsCard(steps: steps, goal: profile.stepGoal)
                    }

                    Text("Meals")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(Color.ink)
                        .accessibilityAddTraits(.isHeader)
                        .padding(.horizontal, 4)
                        .padding(.top, 16)
                }
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)

                // One section per meal, so iOS draws the card and keeps a swiped food inside it.
                ForEach(Meal.allCases) { meal in
                    mealSection(meal, foods: foods.filter { $0.meal == meal })
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.card)
                .listRowSeparatorTint(.hairline)
            }
            .listStyle(.insetGrouped)
            .listSectionSpacing(12)
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .contentMargins(.top, 0, for: .scrollContent)
            .environment(\.defaultMinListRowHeight, 0)
            .scrollContentBackground(.hidden)
            .scrollIndicators(.hidden)
            .background { LilacBackground() }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                LilacTabBar(selection: $selectedTab) { onAddFood(.suggested(for: .now)) }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(item: $foodToEdit) { food in
                EditFoodView(food: food)
                    .toolbar(.visible, for: .navigationBar)
            }
        }
        .sheet(isPresented: $showingCalendar) { calendarSheet }
        .onAppear(perform: refreshSteps)
        .onChange(of: healthKitManager.isAuthorized) { refreshSteps() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { refreshSteps() }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 0) {
                Text(dateSubtitle)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.inkOnGlow)
                Text(dateTitle)
                    .font(.largeTitle.weight(.semibold))
                    .foregroundStyle(Color.ink)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Spacer()
            CircleIconButton(systemImage: "calendar", label: "Choose a date") {
                showingCalendar = true
            }
        }
    }

    private var isNearToday: Bool {
        let calendar = Calendar.current
        return calendar.isDateInToday(selectedDate) || calendar.isDateInYesterday(selectedDate)
            || calendar.isDateInTomorrow(selectedDate)
    }

    private var dateTitle: String {
        isNearToday ? DateFormatter.dateLabel(for: selectedDate)
                    : selectedDate.formatted(.dateTime.weekday(.wide))
    }

    private var dateSubtitle: String {
        isNearToday ? selectedDate.formatted(.dateTime.weekday(.wide).day().month(.wide))
                    : selectedDate.formatted(.dateTime.day().month(.wide).year())
    }

    private var calendarSheet: some View {
        VStack(spacing: 16) {
            DatePicker("Date", selection: Binding(
                get: { selectedDate },
                set: { date in
                    selectedDate = date.atCurrentTime()
                    showingCalendar = false
                }
            ), displayedComponents: .date)
            .datePickerStyle(.graphical)
            .tint(.violetMedium)

            Button("Go to today") {
                selectedDate = .now
                showingCalendar = false
            }
            .buttonStyle(LilacPrimaryButtonStyle())
        }
        .padding(16)
        .presentationDetents([.height(500)])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.card)
    }

    // MARK: - Meals

    private func mealSection(_ meal: Meal, foods: [FoodEntry]) -> some View {
        Section {
            MealHeaderRow(
                meal: meal,
                calories: foods.isEmpty ? nil : Int(NutritionCalculator.calculateTotalCalories(from: foods).rounded()),
                isSuggested: meal == .suggested(for: .now),
                onAdd: { onAddFood(meal) }
            )
            .insetRowSeparator()

            ForEach(foods) { food in
                Button {
                    foodToEdit = food
                } label: {
                    FoodLogRow(food: food)
                }
                .buttonStyle(.plain)
                .insetRowSeparator()
                .listRowBackground(FoodRowBackground())
                .contextMenu {
                    ForEach(Meal.allCases.filter { $0 != meal }) { other in
                        Button("Move to \(other.title.lowercased())") { move(food, to: other) }
                    }
                    Button("Delete", systemImage: "trash", role: .destructive) { delete(food) }
                } preview: {
                    FoodLogRow(food: food)
                        .frame(width: 340)
                        .background(Color.card)
                }
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) { delete(food) } label: {
                        Label("Delete", systemImage: "trash")
                            .labelStyle(.iconOnly)
                    }
                }
            }
        }
    }

    private var loggedDays: Set<Date> {
        Set(allFoods.map { Calendar.current.startOfDay(for: $0.date) })
    }

    // MARK: - Actions

    private func delete(_ food: FoodEntry) {
        withAnimation {
            context.delete(food)
            save()
        }
    }

    private func move(_ food: FoodEntry, to meal: Meal) {
        withAnimation {
            food.meal = meal
            save()
        }
    }

    private func save() {
        do {
            try context.save()
        } catch {
            print("Failed to save food log: \(error)")
        }
    }

    private func refreshSteps() {
        healthKitManager.fetchTodayStepsWithCaching { steps = Int($0) }
    }
}

#Preview {
    MainView(selectedDate: .constant(.now), selectedTab: .constant(.food), onAddFood: { _ in })
        .modelContainer(for: [FoodEntry.self, UserProfile.self], inMemory: true)
        .environmentObject(HealthKitManager())
}
