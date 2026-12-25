//
//  ProfileView.swift
//  NutriBuddyApp
//
//  Created by Lika Nozadze on 8/24/25.
//

import SwiftUI
import SwiftData

/// Daily targets, and the answers they are worked out from.
struct ProfileView: View {
    @Binding var selectedTab: AppTab
    let onAddFood: () -> Void

    @Query private var profiles: [UserProfile]

    var body: some View {
        if let profile = profiles.first {
            ProfileContent(profile: profile, selectedTab: $selectedTab, onAddFood: onAddFood)
                .id(profile.persistentModelID)
        }
    }
}

private struct ProfileContent: View {
    let profile: UserProfile
    @Binding var selectedTab: AppTab
    let onAddFood: () -> Void

    @State private var draft: ProfileDraft
    @State private var editing: ProfileField?
    @State private var showsSaved = false
    @State private var saveFailed = false
    @Environment(\.modelContext) private var context

    init(profile: UserProfile, selectedTab: Binding<AppTab>, onAddFood: @escaping () -> Void) {
        self.profile = profile
        _selectedTab = selectedTab
        self.onAddFood = onAddFood
        _draft = State(initialValue: ProfileDraft(profile))
    }

    private var saved: ProfileDraft { ProfileDraft(profile) }
    private var hasChanges: Bool { draft != saved }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Profile")
                    .font(.largeTitle.weight(.semibold))
                    .foregroundStyle(Color.ink)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.horizontal, 4)
                    .padding(.bottom, 14)

                DailyTargetCard(profile: draft.preview,
                                previousCalories: draft.dailyCalories == saved.dailyCalories ? nil : saved.dailyCalories)

                section("Goal", fields: [.goal, .activity, .steps])
                section("About you", fields: [.weight, .height, .age, .sex])

                // Open Food Facts asks for a link to its site and the name of its license.
                VStack(spacing: 4) {
                    Text("Food data: USDA FoodData Central")
                    Text("Barcodes: [Open Food Facts](https://openfoodfacts.org) ([ODbL license](https://opendatacommons.org/licenses/odbl/1-0/))")
                }
                .font(.footnote)
                .foregroundStyle(Color.inkSecondary)
                .tint(.violet)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.top, 24)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 8)
        }
        .scrollIndicators(.hidden)
        .background { LilacBackground() }
        .safeAreaInset(edge: .bottom, spacing: 0) { bottomBar }
        .animation(.easeInOut(duration: 0.25), value: hasChanges)
        .animation(.easeInOut(duration: 0.25), value: showsSaved)
        .sheet(item: $editing) { ProfileFieldEditor(field: $0, draft: $draft) }
        .alert("Couldn't save your profile", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your changes are still here. Please try again.")
        }
    }

    // MARK: - Rows

    private func section(_ title: String, fields: [ProfileField]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color.ink)
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, 4)
            VStack(spacing: 0) {
                ForEach(fields) { field in
                    ProfileRow(title: field.title, value: field.value(in: draft),
                               isChanged: field.value(in: draft) != field.value(in: saved)) { editing = field }
                    if field != fields.last {
                        Rectangle().fill(Color.hairline).frame(height: 1)
                    }
                }
            }
            .padding(.horizontal, 18)
            .lilacCard()
        }
        .padding(.top, 24)
    }

    // MARK: - Saving

    private var bottomBar: some View {
        VStack(spacing: 0) {
            if hasChanges {
                Button("Save changes", action: save)
                    .buttonStyle(LilacPrimaryButtonStyle())
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .background {
                        LinearGradient(colors: [.screenBackground.opacity(0), .screenBackground], startPoint: .top, endPoint: .center)
                    }
            } else if showsSaved {
                savedToast
            }
            LilacTabBar(selection: $selectedTab, onAdd: onAddFood)
                .background(hasChanges ? Color.screenBackground : .clear)
        }
    }

    private var savedToast: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Color.violetFill, in: Circle())
                .accessibilityHidden(true)
            Text("Profile saved")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 54)
        .background(Color.toast, in: RoundedRectangle(cornerRadius: 27, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .task {
            AccessibilityNotification.Announcement("Profile saved").post()
            // Leaves early only when the message is already gone.
            guard (try? await Task.sleep(for: .seconds(3))) != nil else { return }
            showsSaved = false
        }
    }

    private func save() {
        // Changes the saved profile in place, so its creation date stays.
        draft.apply(to: profile)
        do {
            try context.save()
            showsSaved = true
        } catch {
            print("Failed to save profile: \(error)")
            context.rollback()
            saveFailed = true
        }
    }
}

// MARK: - Pieces

private struct DailyTargetCard: View {
    let profile: UserProfile
    /// Set while there are unsaved changes that move the target.
    let previousCalories: Int?

    @ScaledMetric(relativeTo: .largeTitle) private var numberSize: CGFloat = 44
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    let heading = dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 8))
                    heading {
                        Text("Daily target")
                            .font(.subheadline)
                            .foregroundStyle(Color.inkSecondary)
                        if let previousCalories {
                            Text("was \(previousCalories.formatted())")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Color.violet)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(Color.violetSoft, in: Capsule())
                        }
                    }
                    .lineLimit(1)
                    .fixedSize()
                    .frame(minHeight: 26)
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(Int(profile.dailyCalorieTarget), format: .number)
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
                    Text("\(Int(profile.bmr).formatted()) kcal burned at rest")
                        .font(.subheadline)
                        .foregroundStyle(Color.inkSecondary)
                }
                .accessibilityElement(children: .combine)
                // Takes its width before the spacer, so the badge can't make the lines wrap.
                .layoutPriority(1)
                Spacer(minLength: 8)
                MacroMixRing(protein: profile.proteinTarget, carbs: profile.carbTarget, fat: profile.fatTarget, lineWidth: 11)
                    .frame(width: 76, height: 76)
            }
            .padding(.horizontal, 4)

            // Cut, not rounded, like the targets on the Food log.
            let tiles = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 6)) : AnyLayout(HStackLayout(spacing: 6))
            tiles {
                MacroGramsTile(macro: .protein, grams: Int(profile.proteinTarget))
                MacroGramsTile(macro: .carbs, grams: Int(profile.carbTarget))
                MacroGramsTile(macro: .fat, grams: Int(profile.fatTarget))
                MacroGramsTile(macro: .fiber, grams: Int(profile.fiberTarget))
            }
        }
        .padding(14)
        .lilacCard()
    }
}

private struct ProfileRow: View {
    let title: String
    let value: String
    let isChanged: Bool
    let action: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                let layout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(spacing: 10))
                layout {
                    Text(title)
                        .foregroundStyle(Color.ink)
                    if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: 0) }
                    Text(value)
                        .fontWeight(.semibold)
                        .foregroundStyle(isChanged ? Color.violet : Color.ink)
                }
                .font(.callout)
                .multilineTextAlignment(.leading)
                if dynamicTypeSize.isAccessibilitySize { Spacer(minLength: 0) }
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.inkSecondary)
            }
            .padding(.vertical, 14)
            .frame(minHeight: 54)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(title)
        .accessibilityValue(isChanged ? "\(value), not saved yet" : value)
    }
}
