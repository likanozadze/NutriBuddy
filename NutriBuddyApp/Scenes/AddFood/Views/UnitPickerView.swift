//
//  UnitPickerView.swift
//  NutriBuddyApp
//

import SwiftUI

/// Sheet for choosing a unit, with what each one weighs for this food.
struct UnitPickerView: View {
    let foodName: String
    let selected: PortionType
    let onSelect: (PortionType) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let units = [PortionType.grams] + PortionType.allCases.filter { $0 != .grams && $0 != .custom }

    var body: some View {
        let columns = dynamicTypeSize >= .accessibility1 ? 1 : 2

        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text("Choose a unit")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color.ink)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.horizontal, 4)
                    .padding(.bottom, 6)
                ForEach(Array(stride(from: 0, to: units.count, by: columns)), id: \.self) { start in
                    HStack(spacing: 8) {
                        ForEach(units[start..<min(start + columns, units.count)], id: \.self, content: card)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 30)
            .padding(.bottom, 16)
        }
        .presentationDetents([.fraction(0.72), .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.screenBackground)
        .presentationCornerRadius(36)
    }

    private func card(_ unit: PortionType) -> some View {
        let isSelected = unit == selected
        return Button { onSelect(unit) } label: {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(unit.fullName)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(Color.ink)
                    Text(weight(of: unit))
                        .font(.subheadline)
                        .foregroundStyle(Color.inkSecondary)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 24, height: 24)
                        .background(Color.violetFill, in: Circle())
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .lilacCard(cornerRadius: 20)
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Color.violet, lineWidth: 2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func weight(of unit: PortionType) -> String {
        guard unit != .grams else { return "Exact weight" }
        return "About \(Int(unit.gramsEquivalent(forFoodNamed: foodName)).formatted()) g"
    }
}
