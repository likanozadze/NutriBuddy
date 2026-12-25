//
//  OnboardingView.swift
//  NutriBuddyApp
//
//  Created by Lika Nozadze on 8/24/25.
//

import SwiftUI
import SwiftData

struct OnboardingView: View {
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var healthKitManager: HealthKitManager
    @StateObject private var viewModel = OnboardingViewModel()
    @State private var movingForward = true

    let onComplete: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 16)
                .padding(.top, 6)

            ScrollView {
                stepContent
                    .padding(.horizontal, 16)
                    .padding(.top, 14)
                    .padding(.bottom, 16)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            .id(viewModel.step)
            .transition(.asymmetric(
                insertion: .move(edge: movingForward ? .trailing : .leading).combined(with: .opacity),
                removal: .move(edge: movingForward ? .leading : .trailing).combined(with: .opacity)
            ))

            footer
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 8)
        }
        .background { LilacBackground() }
        .animation(.snappy(duration: 0.3), value: viewModel.step)
        .alert("Something went wrong", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    // MARK: - Navigation

    private func goNext() {
        movingForward = true
        viewModel.next()
    }

    private func goBack() {
        movingForward = false
        viewModel.back()
    }

    private func finish(connectHealth: Bool) {
        Task {
            if connectHealth {
                await healthKitManager.requestAuthorization()
            } else {
                HealthKitManager.skippedInOnboarding = true
            }
            if viewModel.saveProfile(context: context) {
                onComplete()
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        ZStack {
            switch viewModel.step {
            case .welcome:
                HStack(spacing: 10) {
                    Image(systemName: "leaf.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Color.violetFill, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .accessibilityHidden(true)
                    Text("NutriBuddy")
                        .font(.headline)
                        .foregroundStyle(Color.ink)
                    Spacer()
                }
                .padding(.horizontal, 4)
            case .plan, .health:
                EmptyView()
            case .body, .activity, .goal:
                stepProgress(viewModel.step.questionNumber ?? 1)
            }

            HStack {
                if viewModel.step != .welcome {
                    CircleIconButton(systemImage: "chevron.left", label: "Back", action: goBack)
                }
                Spacer()
                if viewModel.step == .plan { adjustButton }
            }
        }
        .frame(minHeight: 48)
        // Fixed controls: larger text here would push them into each other.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private func stepProgress(_ number: Int) -> some View {
        VStack(spacing: 8) {
            Text("Step \(number) of 3")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color.inkOnGlow)
            HStack(spacing: 4) {
                ForEach(1...3, id: \.self) { step in
                    Capsule()
                        .fill(step <= number ? Color.violet : .stepAhead)
                        .frame(width: 40, height: 5)
                }
            }
            .accessibilityHidden(true)
        }
    }

    private var adjustButton: some View {
        Button {
            movingForward = false
            viewModel.go(to: .goal)
        } label: {
            Text("Adjust")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.ink)
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .background(Color.card, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Goes back to your goal")
    }

    // MARK: - Content

    @ViewBuilder
    private var stepContent: some View {
        switch viewModel.step {
        case .welcome: WelcomeStep()
        case .body: BodyStep(viewModel: viewModel)
        case .activity: ActivityStep(viewModel: viewModel)
        case .goal: GoalStep(viewModel: viewModel)
        case .plan: PlanStep(viewModel: viewModel)
        case .health: HealthStep()
        }
    }

    // MARK: - Footer

    private var footer: some View {
        VStack(spacing: 4) {
            switch viewModel.step {
            case .welcome:
                mainButton("Get started", action: goNext)
            case .body, .activity, .plan:
                mainButton("Continue", action: goNext)
            case .goal:
                mainButton("See my plan", action: goNext)
            case .health:
                mainButton("Connect Apple Health") { finish(connectHealth: true) }
                Button { finish(connectHealth: false) } label: {
                    Text("Not now")
                        .font(.headline)
                        .foregroundStyle(Color.ink)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func mainButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .buttonStyle(LilacPrimaryButtonStyle())
            .multilineTextAlignment(.center)
    }
}

// MARK: - Shared components

private struct StepTitle: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.title.weight(.semibold))
                .foregroundStyle(Color.ink)
                .accessibilityAddTraits(.isHeader)
            Text(subtitle)
                .font(.callout)
                .foregroundStyle(Color.inkOnGlow)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
        .padding(.bottom, 20)
    }
}

/// Small heading above a control.
private struct FieldLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(Color.inkOnGlow)
            .padding(.horizontal, 4)
            .padding(.bottom, 8)
    }
}

private struct Hairline: View {
    var body: some View {
        Rectangle().fill(Color.hairline).frame(height: 1)
    }
}

/// White card with an icon and a line of text per row.
private struct IconList: View {
    let rows: [(icon: String, text: String)]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(rows, id: \.text) { row in
                HStack(spacing: 14) {
                    Image(systemName: row.icon)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Color.violet)
                        .frame(width: 38, height: 38)
                        .background(Color.violetSoft, in: Circle())
                        .accessibilityHidden(true)
                    Text(row.text)
                        .font(.callout.weight(.medium))
                        .foregroundStyle(Color.ink)
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 9)
                if row.text != rows.last?.text {
                    Hairline().padding(.leading, 52)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 7)
        .lilacCard()
    }
}

// MARK: - 1 · Welcome

private struct WelcomeStep: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var ringProgress = 0.0

    /// The same illustration as the app icon, not real targets.
    private let slices: [(macro: MacroKind, start: Double, end: Double)] = [
        (.protein, 0.01, 0.26),
        (.carbs, 0.28, 0.55),
        (.fat, 0.57, 0.81),
        (.fiber, 0.83, 0.99)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ring
                .frame(maxWidth: .infinity)
                .padding(.bottom, 16)

            HStack(spacing: 20) {
                ForEach(slices, id: \.macro) { macro, _, _ in
                    HStack(spacing: 6) {
                        Circle().fill(macro.color).frame(width: 8, height: 8)
                        Text(macro.name)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(Color.inkOnGlow)
                    }
                }
            }
            .lineLimit(1)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .frame(maxWidth: .infinity)
            .padding(.bottom, 24)
            .accessibilityHidden(true)

            StepTitle(title: "Know what's on\nyour plate",
                      subtitle: "Calories and macros, matched to your body and your goal. No ads, no feeds.")

            IconList(rows: [
                ("barcode.viewfinder", "Scan a barcode"),
                ("magnifyingglass", "Search the USDA food database"),
                ("plus.circle", "Re-add favourites in one tap")
            ])
        }
    }

    private var ring: some View {
        ZStack {
            ForEach(slices, id: \.macro) { macro, start, end in
                Circle()
                    .trim(from: start, to: end)
                    .stroke(macro.color, lineWidth: 18)
            }
        }
        .mask {
            // Draws the ring in.
            Circle()
                .trim(from: 0, to: ringProgress)
                .stroke(.black, lineWidth: 60)
        }
        // Starts at the bottom, so protein sits bottom left like on the icon.
        .rotationEffect(.degrees(90))
        .padding(26)
        .background(Color.card, in: Circle())
        .overlay {
            Image(systemName: "fork.knife")
                .font(.system(size: 32, weight: .medium))
                .foregroundStyle(Color.onInk)
                .frame(width: 84, height: 84)
                .background(Color.ink, in: Circle())
        }
        .frame(width: 196, height: 196)
        .compositingGroup()
        .shadow(color: .cardShadow.opacity(0.08), radius: 16, y: 8)
        .accessibilityHidden(true)
        .onAppear {
            guard ringProgress == 0 else { return }
            if reduceMotion {
                ringProgress = 1
            } else {
                withAnimation(.easeOut(duration: 1.1).delay(0.2)) { ringProgress = 1 }
            }
        }
    }
}

// MARK: - 2 · About you

private struct BodyStep: View {
    @ObservedObject var viewModel: OnboardingViewModel
    @State private var openField: Field? = .height

    private enum Field { case age, height, weight }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            StepTitle(title: "About you",
                      subtitle: "We use these to estimate how much energy your body burns at rest.")

            FieldLabel(text: "Sex for the formula")
            LilacSegments(label: "Sex for the formula", options: [Gender.female, .male],
                          selection: $viewModel.gender) { $0.rawValue }
                .padding(.bottom, 14)

            VStack(spacing: 0) {
                row(.age, label: "Age", value: "\(viewModel.age)", unit: "years")
                if openField == .age { agePicker }
                Hairline()
                row(.height, label: "Height", value: viewModel.heightText.value, unit: viewModel.heightText.unit)
                if openField == .height { heightPicker }
                Hairline()
                row(.weight, label: "Weight", value: viewModel.weightText.value, unit: viewModel.weightText.unit)
                if openField == .weight { weightPicker }
            }
            .padding(.horizontal, 18)
            .lilacCard()

            LilacSegments(label: "Units", options: MeasurementSystem.allCases, selection: $viewModel.units) { $0.rawValue }
                .frame(maxWidth: 230)
                .frame(maxWidth: .infinity)
                .padding(.top, 14)

            Label("Stored only on this iPhone", systemImage: "lock")
                .font(.footnote)
                .foregroundStyle(Color.inkSecondary)
                .frame(maxWidth: .infinity)
                .padding(.top, 18)
        }
        .sensoryFeedback(.selection, trigger: viewModel.gender)
        .sensoryFeedback(.selection, trigger: viewModel.units)
    }

    private func row(_ field: Field, label: String, value: String, unit: String) -> some View {
        let isOpen = openField == field
        return Button {
            withAnimation(.snappy) { openField = isOpen ? nil : field }
        } label: {
            HStack(spacing: 6) {
                Text(label).fontWeight(.medium)
                Spacer()
                Text(value).fontWeight(.semibold)
                if !unit.isEmpty {
                    Text(unit).foregroundStyle(Color.inkSecondary)
                }
            }
            .font(.callout)
            .foregroundStyle(isOpen ? Color.violet : Color.ink)
            .frame(minHeight: 54)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(label)
        .accessibilityValue("\(value) \(unit)")
        .accessibilityHint(isOpen ? "Hides the picker" : "Shows a picker")
    }

    private var agePicker: some View {
        Picker("Age", selection: $viewModel.age) {
            ForEach(OnboardingViewModel.ageRange, id: \.self) { Text("\($0)").tag($0) }
        }
        .pickerStyle(.wheel)
        .frame(height: 150)
    }

    @ViewBuilder
    private var heightPicker: some View {
        switch viewModel.units {
        case .metric:
            Picker("Height", selection: $viewModel.heightCm) {
                ForEach(OnboardingViewModel.heightRangeCm, id: \.self) { Text("\($0) cm").tag($0) }
            }
            .pickerStyle(.wheel)
            .frame(height: 150)
        case .imperial:
            Picker("Height", selection: Binding(
                get: { viewModel.heightInches },
                set: { viewModel.heightInches = $0 }
            )) {
                ForEach(48...90, id: \.self) { Text("\($0 / 12) ft \($0 % 12) in").tag($0) }
            }
            .pickerStyle(.wheel)
            .frame(height: 150)
        }
    }

    @ViewBuilder
    private var weightPicker: some View {
        switch viewModel.units {
        case .metric:
            Picker("Weight", selection: Binding(
                get: { viewModel.weightKgWhole },
                set: { viewModel.weightKgWhole = $0 }
            )) {
                ForEach(OnboardingViewModel.weightRangeKg, id: \.self) { Text("\($0) kg").tag($0) }
            }
            .pickerStyle(.wheel)
            .frame(height: 150)
        case .imperial:
            Picker("Weight", selection: Binding(
                get: { viewModel.weightPounds },
                set: { viewModel.weightPounds = $0 }
            )) {
                ForEach(66...551, id: \.self) { Text("\($0) lb").tag($0) }
            }
            .pickerStyle(.wheel)
            .frame(height: 150)
        }
    }
}

// MARK: - 3 · Activity

private struct ActivityStep: View {
    @ObservedObject var viewModel: OnboardingViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            StepTitle(title: "How active are you?",
                      subtitle: "Think of a typical week, including work and workouts.")

            VStack(spacing: 8) {
                ForEach(ActivityLevel.allCases, id: \.self) { level in
                    LilacOptionCard(title: level.title, detail: level.detail, systemImage: level.symbol,
                                    isSelected: viewModel.activity == level) { viewModel.activity = level }
                }
            }

            Text("Not sure? Choose the lower one.\nYou can change it in Profile.")
                .font(.footnote)
                .foregroundStyle(Color.inkSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.top, 18)
        }
        .sensoryFeedback(.selection, trigger: viewModel.activity)
    }
}

// MARK: - 4 · Goal

private struct GoalStep: View {
    @ObservedObject var viewModel: OnboardingViewModel

    @ScaledMetric(relativeTo: .largeTitle) private var numberSize: CGFloat = 44
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let scaleMin = 1200.0
    private let scaleMax = 3200.0

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            StepTitle(title: "What's your goal?",
                      subtitle: "Your daily target updates as you choose.")

            LilacSegments(label: "Goal", options: GoalDirection.allCases, selection: $viewModel.direction) { $0.rawValue }
                .padding(.bottom, 20)

            if viewModel.direction != .maintain {
                FieldLabel(text: "Pace per week")
                PaceButtons(pace: $viewModel.pace)
                    .padding(.bottom, 10)
                Text(paceNote)
                    .font(.footnote)
                    .foregroundStyle(Color.inkSecondary)
                    .padding(.horizontal, 4)
                    .padding(.bottom, 20)
            }

            targetCard

            if viewModel.isBelowSafeMinimum {
                LowTargetWarning(isLosing: viewModel.direction == .lose)
                    .padding(.top, 10)
            }
        }
        .animation(.snappy, value: viewModel.direction)
        .sensoryFeedback(.selection, trigger: viewModel.goal)
    }

    private var paceNote: String {
        let monthly = (viewModel.pace * 4.3).formatted(.number.precision(.fractionLength(1)))
        return viewModel.direction == .lose
            ? "About \(monthly) kg a month"
            : "About \(monthly) kg a month, best with strength training"
    }

    private var targetCard: some View {
        let kcal = viewModel.dailyCalories
        let maintenance = viewModel.maintenanceCalories
        let diff = kcal - maintenance
        // Below the scale, keep a small piece so the bar never looks empty.
        let fraction = min(max((Double(kcal) - scaleMin) / (scaleMax - scaleMin), 0.03), 1)
        let marker = min(max((Double(maintenance) - scaleMin) / (scaleMax - scaleMin), 0), 1)
        let heading = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout())

        return VStack(alignment: .leading, spacing: 12) {
            heading {
                Text("Daily target")
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(diff == 0 ? "Your maintenance"
                     : "\(abs(diff).formatted()) \(diff > 0 ? "above" : "below") maintenance")
                    .layoutPriority(1)
            }
            .font(.subheadline)
            .foregroundStyle(Color.inkSecondary)

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(kcal.formatted())
                    .font(.system(size: numberSize, weight: .semibold))
                    .foregroundStyle(Color.ink)
                    .contentTransition(.numericText(value: Double(kcal)))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text("kcal").font(.body).foregroundStyle(Color.inkSecondary)
            }
            .animation(.snappy, value: kcal)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.track)
                    Capsule()
                        .fill(viewModel.isBelowSafeMinimum ? Color.warningText : Color.ink)
                        .frame(width: geo.size.width * fraction)
                    Capsule()
                        .fill(Color.violet)
                        .frame(width: 3, height: 22)
                        .offset(x: geo.size.width * marker - 1.5)
                }
                .animation(.snappy, value: fraction)
            }
            .frame(height: 9)
            .padding(.vertical, 6)

            let maintenanceLabel = Text("Maintenance \(maintenance.formatted())")
                .fontWeight(.medium)
                .foregroundStyle(Color.violet)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(Int(scaleMin).formatted())
                    Spacer()
                    if !dynamicTypeSize.isAccessibilitySize {
                        maintenanceLabel
                        Spacer()
                    }
                    Text(Int(scaleMax).formatted())
                }
                if dynamicTypeSize.isAccessibilitySize { maintenanceLabel }
            }
            .font(.footnote)
            .foregroundStyle(Color.inkSecondary)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }
        .padding(18)
        .lilacCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Daily target \(kcal) kilocalories, maintenance \(maintenance)")
    }
}

// MARK: - 5 · Your plan

private struct PlanStep: View {
    @ObservedObject var viewModel: OnboardingViewModel

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let profile = viewModel.preview

        VStack(alignment: .leading, spacing: 0) {
            StepTitle(title: "Your daily plan", subtitle: viewModel.goalSummary)

            VStack(spacing: 18) {
                MacroMixRing(protein: profile.proteinTarget, carbs: profile.carbTarget, fat: profile.fatTarget, lineWidth: 18)
                    .overlay {
                        VStack(spacing: 0) {
                            Text(viewModel.dailyCalories.formatted())
                                .font(.system(size: 40, weight: .semibold))
                                .foregroundStyle(Color.ink)
                            Text("kcal a day")
                                .font(.system(size: 15))
                                .foregroundStyle(Color.inkSecondary)
                        }
                    }
                    .frame(width: 200, height: 200)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(viewModel.dailyCalories) kilocalories a day")

                VStack(spacing: 0) {
                    Hairline()
                    macroRow(.protein, why: proteinReason, grams: profile.proteinTarget)
                    Hairline()
                    macroRow(.carbs, why: "Fuel for workouts and focus", grams: profile.carbTarget)
                    Hairline()
                    macroRow(.fat, why: "Keeps you full, supports hormones", grams: profile.fatTarget)
                    Hairline()
                    macroRow(.fiber, why: "Part of your carbs, helps digestion", grams: profile.fiberTarget)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 22)
            .padding(.bottom, 6)
            .lilacCard()

            Text("Estimated with the Mifflin–St Jeor equation. Treat it as a start and adjust after two weeks.")
                .font(.footnote)
                .foregroundStyle(Color.inkSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .padding(.top, 16)
        }
    }

    private var proteinReason: String {
        switch viewModel.direction {
        case .lose: return "Protects muscle while you lose"
        case .maintain: return "Keeps muscle and keeps you full"
        case .gain: return "Builds muscle as you gain"
        }
    }

    private func macroRow(_ macro: MacroKind, why: String, grams: Double) -> some View {
        // Grams go under the text when very large text needs the width.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 8))
        return HStack(spacing: 12) {
            Circle().fill(macro.color).frame(width: 12, height: 12)
            layout {
                VStack(alignment: .leading, spacing: 1) {
                    Text(macro.name)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(Color.ink)
                    Text(why)
                        .font(.footnote)
                        .foregroundStyle(Color.inkSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                // Cut, not rounded, the same way the Food log shows it.
                Text("\(Int(grams)) g")
                    .font(.headline)
                    .foregroundStyle(Color.ink)
                    .fixedSize()
            }
        }
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - 6 · Apple Health

private struct HealthStep: View {
    private let exampleSteps = 6240

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            stepsPreview
                .frame(maxWidth: .infinity)
                .padding(.bottom, 32)

            StepTitle(title: "See your steps next\nto your food",
                      subtitle: "Movement and meals in one place make it easier to spot what is working.")

            IconList(rows: [
                ("checkmark", "We read your step count only"),
                ("checkmark", "Steps don't change your calorie target"),
                ("checkmark", "We never write to Apple Health"),
                ("checkmark", "Nothing leaves this iPhone")
            ])
        }
    }

    private var stepsPreview: some View {
        let goal = UserProfile.defaultStepGoal
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(.pink)
                    .frame(width: 44, height: 44)
                    .background(Color.pink.opacity(0.12), in: Circle())
                VStack(alignment: .leading, spacing: 1) {
                    Text("Steps today").font(.callout.weight(.semibold)).foregroundStyle(Color.ink)
                    Text("Apple Health").font(.footnote).foregroundStyle(Color.inkSecondary)
                }
            }
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(exampleSteps.formatted())
                    .font(.system(size: 38, weight: .semibold))
                    .foregroundStyle(Color.ink)
                Text("of \(goal.formatted())")
                    .font(.callout)
                    .foregroundStyle(Color.inkSecondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.track)
                    Capsule().fill(Color.violet)
                        .frame(width: geo.size.width * Double(exampleSteps) / Double(goal))
                }
            }
            .frame(height: 9)
        }
        .padding(20)
        .frame(maxWidth: 320)
        .lilacCard()
        .compositingGroup()
        .shadow(color: .cardShadow.opacity(0.06), radius: 14, y: 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Example: \(exampleSteps.formatted()) of \(goal.formatted()) steps today")
    }
}

#Preview {
    OnboardingView(onComplete: {})
        .environmentObject(HealthKitManager())
        .modelContainer(for: [FoodEntry.self, UserProfile.self], inMemory: true)
}
