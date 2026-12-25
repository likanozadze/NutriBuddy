//
//  LilacComponents.swift
//  NutriBuddyApp
//
//  Shared building blocks for the lilac design.
//

import SwiftUI

// MARK: - Background

/// Plain screen with the lilac glow at the top.
struct LilacBackground: View {
    var glowHeight: CGFloat = 330

    var body: some View {
        Color.screenBackground
            .overlay(alignment: .top) {
                LinearGradient(colors: [.glowLight, .glowDeep],
                               startPoint: UnitPoint(x: 0.05, y: 0.35),
                               endPoint: UnitPoint(x: 0.8, y: 0))
                    .overlay {
                        LinearGradient(stops: [
                            .init(color: .screenBackground.opacity(0), location: 0.1),
                            .init(color: .screenBackground.opacity(0.45), location: 0.55),
                            .init(color: .screenBackground, location: 1)
                        ], startPoint: .top, endPoint: .bottom)
                    }
                    .frame(height: glowHeight)
            }
            .ignoresSafeArea()
    }
}

// MARK: - Cards

extension View {
    /// Rounded card. The caller sets its own padding.
    func lilacCard(cornerRadius: CGFloat = 24) -> some View {
        background(Color.card, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

// MARK: - Buttons

/// Round icon button, at least 44 points so it is easy to tap.
struct CircleIconButton: View {
    enum Kind { case primary, soft, plain, added }

    let systemImage: String
    let label: String
    var kind: Kind = .plain
    var size: CGFloat = 44
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundStyle(foreground)
                .frame(width: size, height: size)
                .background(background, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private var foreground: Color {
        switch kind {
        case .primary: return .onInk
        case .added: return .white
        case .soft: return .violet
        case .plain: return .ink
        }
    }

    private var background: Color {
        switch kind {
        case .primary: return .ink
        case .soft: return .violetSoft
        case .plain: return .card
        case .added: return .violetFill
        }
    }
}

/// Full-width black button (white in dark mode) for the main action on a screen.
struct LilacPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(isEnabled ? Color.onInk : Color.inkSecondary)
            .frame(maxWidth: .infinity, minHeight: 58)
            .background(isEnabled ? Color.ink : Color.track, in: Capsule())
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

// MARK: - Progress

/// Ring with a gap at the bottom.
struct ProgressDial<Center: View>: View {
    let progress: Double
    let color: Color
    var lineWidth: CGFloat = 6
    var showsKnob = false
    @ViewBuilder var center: Center

    private var clamped: Double { min(max(progress, 0), 1) }

    var body: some View {
        ZStack {
            Circle()
                .trim(from: 0, to: 0.75)
                .stroke(Color.track, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(135))
            Circle()
                // A tiny minimum keeps the rounded starting dot visible at zero.
                .trim(from: 0, to: max(0.75 * clamped, 0.0001))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(135))
            if showsKnob {
                GeometryReader { proxy in
                    Circle()
                        .strokeBorder(color, lineWidth: lineWidth * 0.55)
                        .background(Color.card, in: Circle())
                        .frame(width: lineWidth * 1.8, height: lineWidth * 1.8)
                        .position(x: proxy.size.width / 2, y: 0)
                        .rotationEffect(.degrees(-135 + 270 * clamped))
                }
            }
            center
        }
        .animation(.easeInOut(duration: 0.5), value: clamped)
        .accessibilityHidden(true)
    }
}

/// Small ring showing how a food's calories split between protein, carbs and fat.
struct MacroMixRing: View {
    let protein: Double
    let carbs: Double
    let fat: Double
    var lineWidth: CGFloat = 6

    private struct Slice: Identifiable {
        let kind: MacroKind
        let start: Double
        let end: Double
        var id: MacroKind { kind }
    }

    private var slices: [Slice] {
        let shares: [(MacroKind, Double)] = [(.protein, protein * 4), (.carbs, carbs * 4), (.fat, fat * 9)]
            .filter { $0.1 > 0 }
        let total = shares.reduce(0) { $0 + $1.1 }
        guard total > 0 else { return [] }
        let gap = shares.count > 1 ? 0.012 : 0
        var position = 0.0
        return shares.map { kind, value in
            let share = value / total
            defer { position += share }
            return Slice(kind: kind, start: position + gap, end: max(position + share - gap, position + gap))
        }
    }

    var body: some View {
        ZStack {
            if slices.isEmpty {
                Circle().stroke(Color.track, lineWidth: lineWidth)
            }
            ForEach(slices) { slice in
                Circle()
                    .trim(from: slice.start, to: slice.end)
                    .stroke(slice.kind.color, style: StrokeStyle(lineWidth: lineWidth))
                    .rotationEffect(.degrees(-90))
            }
        }
        .padding(lineWidth / 2)
        .accessibilityHidden(true)
    }
}

// MARK: - Tab bar

enum AppTab: Hashable {
    case food, profile
}

/// Floating bar with Food, add and Profile.
struct LilacTabBar: View {
    @Binding var selection: AppTab
    let onAdd: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            tab(.food, icon: "fork.knife", label: "Food")
            CircleIconButton(systemImage: "plus", label: "Add food", kind: .primary, size: 56, action: onAdd)
            tab(.profile, icon: "person", label: "Profile")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.card, in: Capsule())
        .shadow(color: .cardShadow.opacity(0.14), radius: 14, y: 8)
        .padding(.top, 12)
        .padding(.bottom, 4)
        .frame(maxWidth: .infinity)
        .background {
            LinearGradient(colors: [.screenBackground.opacity(0), .screenBackground],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
                .allowsHitTesting(false)
        }
    }

    private func tab(_ tab: AppTab, icon: String, label: String) -> some View {
        Button {
            selection = tab
        } label: {
            Image(systemName: icon)
                .font(.system(size: 21, weight: .medium))
                .foregroundStyle(selection == tab ? Color.violet : Color.inkSecondary)
                .frame(width: 52, height: 52)
                .background(selection == tab ? Color.violetSoft : .clear, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(selection == tab ? .isSelected : [])
    }
}

// MARK: - Macro tile

/// Grams of one macro on a pale tile.
struct MacroGramsTile: View {
    let macro: MacroKind
    /// Nil shows a dash, for a number the database doesn't have.
    let grams: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(grams.map { "\($0) g" } ?? "–")
                .font(.headline)
                .foregroundStyle(Color.ink)
                .accessibilityLabel(grams.map { "\($0) g" } ?? "Unknown")
            HStack(spacing: 5) {
                Circle().fill(macro.color).frame(width: 7, height: 7)
                Text(macro.name)
                    .font(.footnote)
                    .foregroundStyle(Color.inkSecondary)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.tile, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Choices

/// Pill with one violet segment, for two or three short options.
struct LilacSegments<Value: Hashable>: View {
    let label: String
    let options: [Value]
    @Binding var selection: Value
    let title: (Value) -> String

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // Stacked when very large text needs the width.
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
        layout {
            ForEach(options, id: \.self) { option in
                let isSelected = option == selection
                Button { selection = option } label: {
                    Text(title(option))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isSelected ? .white : Color.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(isSelected ? Color.violetFill : .clear, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(4)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
    }
}

/// Card with an icon, a title and a short explanation, one of which is chosen.
struct LilacOptionCard: View {
    let title: String
    let detail: String
    let systemImage: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(isSelected ? .white : Color.ink)
                    .frame(width: 44, height: 44)
                    .background(isSelected ? Color.violetFill : Color.tile, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(Color.ink)
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(Color.inkSecondary)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                ZStack {
                    if isSelected {
                        Circle().fill(Color.violetFill)
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                    } else {
                        Circle().strokeBorder(Color.inkSecondary.opacity(0.5), lineWidth: 1.5)
                    }
                }
                .frame(width: 24, height: 24)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .lilacCard(cornerRadius: 22)
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color.violet, lineWidth: 2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(detail)")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}
