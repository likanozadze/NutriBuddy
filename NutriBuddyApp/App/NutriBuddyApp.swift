//
//  NutriBuddyAppApp.swift
//  NutriBuddyApp
//
//  Created by Lika Nozadze on 8/23/25.
//

import SwiftUI
import SwiftData

@main
struct NutriBuddyApp: App {
    @StateObject private var healthKitManager = HealthKitManager()
    var body: some Scene {
        WindowGroup {
            MainAppView()
                .environmentObject(healthKitManager)
        }
        .modelContainer(for: [FoodEntry.self, UserProfile.self])
    }
}


// MARK: - Main App View
struct MainAppView: View {
    @Query private var profiles: [UserProfile]
    @State private var mealToAddTo: Meal?
    @State private var selectedTab: AppTab = .food
    @State private var selectedDate = Date()
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var healthKitManager: HealthKitManager

    var body: some View {
        Group {
            if profiles.isEmpty {
                OnboardingView {}
            } else {
                TabView(selection: $selectedTab) {
                    MainView(selectedDate: $selectedDate,
                             selectedTab: $selectedTab,
                             onAddFood: { mealToAddTo = $0 })
                        .toolbar(.hidden, for: .tabBar)
                        .tag(AppTab.food)

                    ProfileView(selectedTab: $selectedTab, onAddFood: {
                        // Show the food log so the new food is visible after adding.
                        selectedTab = .food
                        mealToAddTo = .suggested(for: .now)
                    })
                        .toolbar(.hidden, for: .tabBar)
                        .tag(AppTab.profile)
                }
                .sheet(item: $mealToAddTo) { meal in
                    AddFoodView(selectedDate: dateForNewFood, meal: meal, context: context)
                }
                .task {
                    // People who finished onboarding already answered (or skipped) the
                    // Health prompt, so this never shows it a second time.
                    if !HealthKitManager.skippedInOnboarding {
                        await healthKitManager.requestAuthorization()
                    }
                }
            }
        }
        // The lilac design has no dark version.
        .preferredColorScheme(.light)
    }

    /// Today's foods get the current time; other days keep the chosen date.
    private var dateForNewFood: Date {
        Calendar.current.isDateInToday(selectedDate) ? .now : selectedDate
    }
}
