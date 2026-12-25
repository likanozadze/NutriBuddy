//
//  WeekStrip.swift
//  NutriBuddyApp
//

import SwiftUI

/// One week of days. Swipe sideways to see other weeks.
struct WeekStrip: View {
    @Binding var selectedDate: Date
    /// Start of each day that has food logged.
    let loggedDays: Set<Date>

    @State private var visibleWeek: Date?
    @ScaledMetric(relativeTo: .callout) private var dayCircle: CGFloat = 38

    private let calendar = Calendar.current

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(weeks, id: \.self) { week in
                    HStack(spacing: 6) {
                        ForEach(days(in: week), id: \.self, content: dayButton)
                    }
                    .padding(.horizontal, 16)
                    .containerRelativeFrame(.horizontal)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $visibleWeek)
        .scrollIndicators(.hidden)
        .frame(height: min(dayCircle, 46) + 38)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .onAppear { visibleWeek = startOfWeek(selectedDate) }
        .onChange(of: selectedDate) { _, date in
            withAnimation { visibleWeek = startOfWeek(date) }
        }
    }

    private func dayButton(_ day: Date) -> some View {
        let isSelected = calendar.isDate(day, inSameDayAs: selectedDate)
        let isFuture = day > calendar.startOfDay(for: .now)
        let isLogged = loggedDays.contains(day)

        return Button {
            selectedDate = day.atCurrentTime(calendar)
        } label: {
            VStack(spacing: 5) {
                Text(day, format: .dateTime.weekday(.abbreviated))
                    .font(.footnote.weight(isSelected ? .semibold : .medium))
                    .foregroundStyle(isFuture ? Color.inkOnGlow : Color.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(day, format: .dateTime.day())
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(isSelected ? .white : isFuture ? Color.inkOnGlow : Color.ink)
                    .frame(width: min(dayCircle, 46), height: min(dayCircle, 46))
                    .background(isSelected ? Color.violetFill : isFuture ? Color.dayCircleFuture : Color.dayCircle, in: Circle())
                    .overlay(alignment: .topTrailing) {
                        if isLogged && !isSelected {
                            loggedBadge
                        }
                    }
            }
            .padding(.top, 8)
            .padding(.bottom, 4)
            .frame(maxWidth: .infinity)
            .background(isSelected ? Color.dayPillSelected : Color.dayPill, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(day, format: .dateTime.weekday(.wide).day().month(.wide)))
        .accessibilityValue(isLogged ? "Food logged" : "No food logged")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var loggedBadge: some View {
        Image(systemName: "checkmark")
            .font(.system(size: 7, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 14, height: 14)
            .background(Color.violetFill, in: Circle())
            .overlay(Circle().stroke(Color.dayBadgeBorder, lineWidth: 1.5))
            .offset(x: 3, y: -3)
    }

    // MARK: - Dates

    /// Half a year back up to this week, stretched when a date outside that is chosen.
    private var weeks: [Date] {
        let thisWeek = startOfWeek(.now)
        let chosen = startOfWeek(selectedDate)
        let halfYearAgo = calendar.date(byAdding: .weekOfYear, value: -26, to: thisWeek) ?? thisWeek
        let last = max(thisWeek, chosen)
        var result: [Date] = []
        var week = min(halfYearAgo, chosen)
        while week <= last {
            result.append(week)
            guard let next = calendar.date(byAdding: .weekOfYear, value: 1, to: week) else { break }
            week = startOfWeek(next)
        }
        return result
    }

    private func startOfWeek(_ date: Date) -> Date {
        calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? calendar.startOfDay(for: date)
    }

    private func days(in week: Date) -> [Date] {
        (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: week) }
    }
}

extension Date {
    /// This day at the present time, so food added to it sorts naturally.
    func atCurrentTime(_ calendar: Calendar = .current) -> Date {
        let now = calendar.dateComponents([.hour, .minute, .second], from: .now)
        return calendar.date(bySettingHour: now.hour ?? 12, minute: now.minute ?? 0,
                             second: now.second ?? 0, of: self) ?? self
    }
}
