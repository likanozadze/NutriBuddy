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

            ScrollView {
                stepContent
                    .padding(.horizontal, 24)
                    .padding(.top, viewModel.step == .welcome ? 24 : 8)
                    .padding(.bottom, 16)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
            .id(viewModel.step)
            .transition(.asymmetric(
                insertion: .move(edge: movingForward ? .trailing : .leading).combined(with: .opacity),
                removal: .move(edge: movingForward ? .leading : .trailing).combined(with: .opacity)
            ))

            footer
                .padding(.horizontal, 24)
                .padding(.bottom, 8)
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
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

    @ViewBuilder
    private var header: some View {
        switch viewModel.step {
        case .welcome, .health:
            Color.clear.frame(height: 8)
        case .plan:
            HStack {
                backButton
                Spacer()
                Button("Adjust") {
                    movingForward = false
                    viewModel.go(to: .goal)
                }
                .font(.body.weight(.medium))
                .tint(.brand)
                .frame(minHeight: 44)
                .padding(.trailing, 8)
            }
        case .body, .activity, .goal:
            let number = viewModel.step.questionNumber ?? 1
            VStack(spacing: 8) {
                ZStack {
                    Text("Step \(number) of 3")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                    HStack {
                        backButton
                        Spacer()
                    }
                }
                ProgressView(value: Double(number), total: 3)
                    .tint(.brand)
                    .padding(.horizontal, 8)
                    .accessibilityHidden(true)
            }
        }
    }

    private var backButton: some View {
        Button(action: goBack) {
            Image(systemName: "chevron.left")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.primary)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Back")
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

    @ViewBuilder
    private var footer: some View {
        switch viewModel.step {
        case .welcome:
            PrimaryButton(title: "Get started", action: goNext)
        case .body:
            VStack(spacing: 12) {
                Label("Stored only on this iPhone", systemImage: "lock")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                PrimaryButton(title: "Continue", action: goNext)
            }
        case .activity, .plan:
            PrimaryButton(title: "Continue", action: goNext)
        case .goal:
            PrimaryButton(title: "See my plan", action: goNext)
        case .health:
            VStack(spacing: 4) {
                PrimaryButton(title: "Connect Apple Health") { finish(connectHealth: true) }
                Button("Not now") { finish(connectHealth: false) }
                    .font(.body.weight(.medium))
                    .tint(.brand)
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
        }
    }
}

// MARK: - Shared components

private struct PrimaryButton: View {
    let title: String
    let action: () -> Void

    init(title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(Color.brandFill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct StepTitle: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.largeTitle.weight(.bold))
                .fixedSize(horizontal: false, vertical: true)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// A ring split into coloured segments with a small gap between them.
private struct MacroRing: View {
    let segments: [(color: Color, fraction: Double)]
    var lineWidth: CGFloat = 16
    /// How much of the ring is drawn, 0...1, so it can draw itself in.
    var progress: Double = 1

    var body: some View {
        ZStack {
            Circle().stroke(Color(.tertiarySystemFill), lineWidth: lineWidth)
            ForEach(Array(starts.enumerated()), id: \.offset) { index, start in
                let segment = segments[index]
                Circle()
                    .trim(from: start, to: max(start, min(start + segment.fraction - 0.008, progress)))
                    .stroke(segment.color, style: StrokeStyle(lineWidth: lineWidth))
                    .rotationEffect(.degrees(-90))
            }
        }
    }

    private var starts: [Double] {
        var running = 0.0
        return segments.map { segment in
            defer { running += segment.fraction }
            return running
        }
    }
}

// MARK: - 1 · Welcome

private struct WelcomeStep: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var ringProgress = 0.0

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(Color.brandFill, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                Text("NutriBuddy")
                    .font(.headline.weight(.bold))
            }

            ZStack {
                Circle().fill(Color(.secondarySystemGroupedBackground))
                MacroRing(segments: [
                    (.proteinColor, 0.31),
                    (.carbsColor, 0.34),
                    (.fatColor, 0.35)
                ], lineWidth: 18, progress: ringProgress)
                .padding(28)
                Image(systemName: "fork.knife")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(Color.brand)
                    .frame(width: 84, height: 84)
                    .background(Color.brandSoft, in: Circle())
            }
            .frame(width: 200, height: 200)
            .frame(maxWidth: .infinity)
            .padding(.top, 32)
            .accessibilityHidden(true)
            .onAppear {
                guard ringProgress == 0 else { return }
                if reduceMotion {
                    ringProgress = 1
                } else {
                    withAnimation(.easeOut(duration: 1.1).delay(0.2)) { ringProgress = 1 }
                }
            }

            HStack(spacing: 16) {
                legend(.proteinColor, "Protein")
                legend(.carbsColor, "Carbs")
                legend(.fatColor, "Fat")
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 14)
            .padding(.bottom, 28)
            .accessibilityHidden(true)

            Text("Know what's on your plate")
                .font(.largeTitle.weight(.bold))
                .padding(.bottom, 10)
            Text("Calories and macros, matched to your body and your goal. No ads, no feeds.")
                .font(.body)
                .foregroundStyle(.secondary)
                .padding(.bottom, 24)

            VStack(alignment: .leading, spacing: 14) {
                feature("barcode.viewfinder", "Scan a barcode")
                feature("magnifyingglass", "Search the USDA food database")
                feature("plus.circle", "Re-add favourites in one tap")
            }
        }
    }

    private func legend(_ color: Color, _ name: String) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(name).font(.footnote.weight(.medium)).foregroundStyle(.secondary)
        }
    }

    private func feature(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(Color.brand)
                .frame(width: 36, height: 36)
                .background(Color.brandSoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            Text(text).font(.subheadline)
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
                .padding(.top, 20)
                .padding(.bottom, 24)

            Text("Sex for the formula")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.bottom, 8)
            Picker("Sex for the formula", selection: $viewModel.gender) {
                Text("Female").tag(Gender.female)
                Text("Male").tag(Gender.male)
            }
            .pickerStyle(.segmented)
            .padding(.bottom, 20)

            VStack(spacing: 0) {
                row(.age, label: "Age", value: "\(viewModel.age)", unit: "years")
                if openField == .age { agePicker }
                Divider().padding(.leading, 16)
                row(.height, label: "Height", value: viewModel.heightText.value, unit: viewModel.heightText.unit)
                if openField == .height { heightPicker }
                Divider().padding(.leading, 16)
                row(.weight, label: "Weight", value: viewModel.weightText.value, unit: viewModel.weightText.unit)
                if openField == .weight { weightPicker }
            }
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

            Picker("Units", selection: $viewModel.units) {
                ForEach(MeasurementSystem.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .frame(width: 200)
            .frame(maxWidth: .infinity)
            .padding(.top, 16)
        }
    }

    private func row(_ field: Field, label: String, value: String, unit: String) -> some View {
        let isOpen = openField == field
        return Button {
            withAnimation(.snappy) { openField = isOpen ? nil : field }
        } label: {
            HStack(spacing: 6) {
                Text(label).foregroundStyle(.primary)
                Spacer()
                Text(value).fontWeight(.semibold)
                if !unit.isEmpty {
                    Text(unit).foregroundStyle(isOpen ? Color.brand : .secondary)
                }
            }
            .foregroundStyle(isOpen ? Color.brand : .primary)
            .padding(.horizontal, 16)
            .frame(minHeight: 54)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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
                .padding(.top, 20)
                .padding(.bottom, 22)

            VStack(spacing: 10) {
                ForEach(ActivityLevel.allCases, id: \.self) { level in
                    option(level)
                }
            }

            Text("Not sure? Choose the lower one. You can change it in Profile.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.top, 16)
        }
    }

    private func option(_ level: ActivityLevel) -> some View {
        let selected = viewModel.activity == level
        return Button {
            viewModel.activity = level
        } label: {
            HStack(spacing: 14) {
                Image(systemName: level.symbol)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(selected ? .white : .secondary)
                    .frame(width: 38, height: 38)
                    .background(selected ? Color.brandFill : Color(.tertiarySystemFill),
                                in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(level.title).font(.body.weight(.semibold)).foregroundStyle(.primary)
                    Text(level.detail).font(.footnote).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(selected ? Color.brand : Color(.tertiaryLabel))
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 68)
            .background(selected ? Color.brandSoft.opacity(0.5) : Color(.secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(selected ? Color.brand : .clear, lineWidth: 2)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: selected)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

// MARK: - 4 · Goal

private struct GoalStep: View {
    @ObservedObject var viewModel: OnboardingViewModel

    private let scaleMin = 1200.0
    private let scaleMax = 3200.0

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            StepTitle(title: "What's your goal?",
                      subtitle: "Your daily target updates as you choose.")
                .padding(.top, 20)
                .padding(.bottom, 24)

            Picker("Goal", selection: $viewModel.direction) {
                ForEach(GoalDirection.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .padding(.bottom, 24)

            if viewModel.direction != .maintain {
                Text("Pace per week")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 10)
                HStack(spacing: 8) {
                    ForEach(WeightGoal.paces, id: \.self) { pace in
                        paceButton(pace)
                    }
                }
                .padding(.bottom, 10)
                Text(paceNote)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 24)
            }

            targetCard

            if viewModel.isBelowSafeMinimum {
                Label("Below \(OnboardingViewModel.lowestSafeCalories.formatted()) kcal is hard to sustain. Consider a slower pace.",
                      systemImage: "exclamationmark.triangle")
                    .font(.footnote)
                    .foregroundStyle(Color.warningText)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.warningBackground,
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.top, 14)
            }
        }
        .animation(.snappy, value: viewModel.direction)
    }

    private var paceNote: String {
        let monthly = (viewModel.pace * 4.3).formatted(.number.precision(.fractionLength(1)))
        return viewModel.direction == .lose
            ? "About \(monthly) kg a month"
            : "About \(monthly) kg a month, best with strength training"
    }

    private func paceButton(_ pace: Double) -> some View {
        let selected = viewModel.pace == pace
        return Button {
            viewModel.pace = pace
        } label: {
            Text("\(OnboardingViewModel.format(pace)) kg")
                .font(.subheadline.weight(selected ? .semibold : .medium))
                .foregroundStyle(selected ? Color.brand : .primary)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(selected ? Color.brandSoft.opacity(0.5) : Color(.secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(selected ? Color.brand : Color(.separator), lineWidth: selected ? 2 : 0.5)
                }
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: selected)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var targetCard: some View {
        let kcal = viewModel.dailyCalories
        let maintenance = viewModel.maintenanceCalories
        let diff = kcal - maintenance
        // Below the scale, keep a small amber piece so the bar never looks empty.
        let fraction = min(max((Double(kcal) - scaleMin) / (scaleMax - scaleMin), 0.03), 1)
        let marker = min(max((Double(maintenance) - scaleMin) / (scaleMax - scaleMin), 0), 1)

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Daily target").font(.subheadline).foregroundStyle(.secondary)
                Spacer()
                Text(diff == 0 ? "Your maintenance"
                     : "\(diff > 0 ? "+" : "−")\(abs(diff).formatted()) vs maintenance")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(kcal.formatted())
                    .font(.system(size: 44, weight: .bold))
                    .contentTransition(.numericText(value: Double(kcal)))
                Text("kcal").font(.title3).foregroundStyle(.secondary)
            }
            .animation(.snappy, value: kcal)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(.tertiarySystemFill))
                    Capsule()
                        .fill(viewModel.isBelowSafeMinimum ? Color.carbsColor : Color.brand)
                        .frame(width: geo.size.width * fraction)
                    RoundedRectangle(cornerRadius: 1)
                        .fill(Color.primary)
                        .frame(width: 2, height: 16)
                        .offset(x: geo.size.width * marker - 1)
                }
                .animation(.snappy, value: fraction)
            }
            .frame(height: 8)

            HStack {
                Text(Int(scaleMin).formatted())
                Spacer()
                Text("Maintenance \(maintenance.formatted())")
                Spacer()
                Text(Int(scaleMax).formatted())
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(22)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Daily target \(kcal) kilocalories, maintenance \(maintenance)")
    }
}

// MARK: - 5 · Your plan

private struct PlanStep: View {
    @ObservedObject var viewModel: OnboardingViewModel

    var body: some View {
        let profile = viewModel.preview
        // Whole grams, cut the same way the Food screen shows them.
        let protein = profile.proteinTarget.rounded(.down)
        let carbs = profile.carbTarget.rounded(.down)
        let fat = profile.fatTarget.rounded(.down)
        let total = max(protein * 4 + carbs * 4 + fat * 9, 1)

        VStack(alignment: .leading, spacing: 0) {
            Text("Your daily plan")
                .font(.largeTitle.weight(.bold))
                .padding(.top, 12)
                .padding(.bottom, 6)
            Text(viewModel.goalSummary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.bottom, 20)

            VStack(spacing: 20) {
                ZStack {
                    MacroRing(segments: [
                        (.proteinColor, protein * 4 / total),
                        (.carbsColor, carbs * 4 / total),
                        (.fatColor, fat * 9 / total)
                    ])
                    VStack(spacing: 2) {
                        Text(viewModel.dailyCalories.formatted())
                            .font(.system(size: 38, weight: .bold))
                        Text("kcal a day").font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                .frame(width: 196, height: 196)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(viewModel.dailyCalories) kilocalories a day")

                VStack(spacing: 0) {
                    macroRow(.proteinColor, "Protein", why: proteinReason, grams: protein)
                    Divider()
                    macroRow(.carbsColor, "Carbs", why: "Fuel for workouts and focus", grams: carbs)
                    Divider()
                    macroRow(.fatColor, "Fat", why: "Keeps you full, supports hormones", grams: fat)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 24)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24, style: .continuous))

            Text("Estimated with the Mifflin–St Jeor equation. Treat it as a starting point and adjust after two weeks.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)
                .padding(.top, 14)
        }
    }

    private var proteinReason: String {
        switch viewModel.direction {
        case .lose: return "Protects muscle while you lose"
        case .maintain: return "Keeps muscle and keeps you full"
        case .gain: return "Builds muscle as you gain"
        }
    }

    private func macroRow(_ color: Color, _ name: String, why: String, grams: Double) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3).fill(color).frame(width: 10, height: 10)
            VStack(alignment: .leading, spacing: 1) {
                Text(name).font(.body.weight(.semibold))
                Text(why).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer()
            Text("\(Int(grams)) g").font(.headline)
        }
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - 6 · Apple Health

private struct HealthStep: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            stepsPreview
                .frame(maxWidth: .infinity)
                .padding(.top, 24)
                .padding(.bottom, 36)

            Text("See your steps next to your food")
                .font(.largeTitle.weight(.bold))
                .padding(.bottom, 10)
            Text("Movement and meals in one place make it easier to spot what's working.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.bottom, 24)

            VStack(alignment: .leading, spacing: 14) {
                point("We read your step count only")
                point("We never write to Apple Health")
                point("Nothing leaves this iPhone")
            }
        }
    }

    private var stepsPreview: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 15))
                    .foregroundStyle(.pink)
                    .frame(width: 34, height: 34)
                    .background(Color.pink.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                Text("Steps today").font(.subheadline.weight(.semibold))
                Spacer()
                Text("Apple Health").font(.footnote).foregroundStyle(.secondary)
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(6240.formatted()).font(.system(size: 32, weight: .bold))
                Text("/ \(8000.formatted())").font(.subheadline).foregroundStyle(.secondary)
            }
            ProgressView(value: 0.78).tint(.brand)
        }
        .padding(20)
        .frame(width: 280)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Example: 6,240 of 8,000 steps today")
    }

    private func point(_ text: String) -> some View {
        Label {
            Text(text).font(.subheadline)
        } icon: {
            Image(systemName: "checkmark").font(.body.weight(.bold)).foregroundStyle(Color.proteinColor)
        }
    }
}

#Preview {
    OnboardingView(onComplete: {})
        .environmentObject(HealthKitManager())
        .modelContainer(for: [FoodEntry.self, UserProfile.self], inMemory: true)
}
