//
//  AddFoodView.swift
//  NutriBuddyApp
//
//  Created by Lika Nozadze on 8/23/25.
//

import SwiftUI
import SwiftData

/// Search, recent foods, barcode and manual entry in one place.
struct AddFoodView: View {
    private enum Screen: Hashable {
        case amount(FoodPick)
        case manual(name: String = "")
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.colorScheme) private var colorScheme
    @StateObject private var viewModel: AddFoodViewModel
    @State private var path: [Screen] = []
    @State private var searchText = ""
    @State private var showsAllBasic = false
    @State private var retry = 0
    @FocusState private var searchFocused: Bool

    init(selectedDate: Date, meal: Meal, context: ModelContext) {
        _viewModel = StateObject(wrappedValue: AddFoodViewModel(selectedDate: selectedDate, meal: meal, context: context))
    }

    private var query: String { searchText.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    searchBar
                    if !query.isEmpty {
                        results
                    } else {
                        CaloriesLeftCard(date: viewModel.selectedDate, highlight: .added(viewModel.lastAdded?.calories ?? 0))
                        if viewModel.recents.isEmpty {
                            firstFood
                        } else {
                            sectionTitle("Recent")
                            ForEach(viewModel.recents, content: recentCard)
                            manualRow
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 16)
            }
            .scrollDismissesKeyboard(.immediately)
            .scrollIndicators(.hidden)
            .background { LilacBackground() }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if let added = viewModel.lastAdded {
                    AddedToast(added: added, onUndo: undo, onExpire: { withAnimation { viewModel.lastAdded = nil } })
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .navigationTitle("Add food")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                        .labelStyle(.iconOnly)
                }
                ToolbarItem(placement: .topBarTrailing) { MealMenu(meal: $viewModel.meal) }
            }
            .navigationDestination(for: Screen.self, destination: destination)
        }
        .tint(.ink)
        .onAppear { viewModel.loadRecents() }
        .task(id: query) {
            showsAllBasic = false
            await viewModel.search(query)
        }
        .task(id: retry) {
            if retry > 0 { await viewModel.searchPackaged(query) }
        }
        .fullScreenCover(isPresented: $viewModel.showingScanner) {
            BarcodeScannerView(
                appearance: colorScheme,
                onFound: { open(.amount($0)) },
                onEnterManually: { open(.manual(name: $0)) },
                onClose: { viewModel.showingScanner = false }
            )
        }
        .alert("Camera is off", isPresented: $viewModel.showingCameraDenied) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            Button("Not now", role: .cancel) {}
        } message: {
            Text("Scanning barcodes needs the camera. You can turn it on in Settings.")
        }
    }

    /// Closes the scanner and shows what comes next.
    private func open(_ screen: Screen) {
        path = [screen]
        viewModel.showingScanner = false
    }

    @ViewBuilder
    private func destination(_ screen: Screen) -> some View {
        switch screen {
        case .amount(let pick):
            FoodAmountView(pick: pick, purpose: .add(viewModel.selectedDate), meal: $viewModel.meal) { grams in
                finish { viewModel.add(pick, grams: grams) }
            }
        case .manual(let name):
            ManualFoodView(name: name, date: viewModel.selectedDate, meal: $viewModel.meal) { food in
                finish { viewModel.add(food) }
            }
        }
    }

    /// Adds from one of the pushed screens, then returns to the refreshed list.
    private func finish(_ add: () -> Void) {
        withAnimation { add() }
        viewModel.loadRecents()
        searchText = ""
        path = []
    }

    private func undo() {
        withAnimation { viewModel.undoLastAdded() }
        viewModel.loadRecents()
    }

    // MARK: - Search

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Color.inkSecondary)
                .accessibilityHidden(true)
            TextField("Search foods", text: $searchText, prompt: Text("Search foods").foregroundStyle(Color.inkSecondary))
                .foregroundStyle(Color.ink)
                .focused($searchFocused)
                .accessibilityLabel("Search foods")
                .submitLabel(.search)
                .autocorrectionDisabled()
            if !searchText.isEmpty {
                Button("Clear search", systemImage: "xmark.circle.fill") { searchText = "" }
                    .labelStyle(.iconOnly)
                    .foregroundStyle(Color.inkSecondary)
                    .frame(width: 32, height: 44)
            }
            CircleIconButton(systemImage: "barcode.viewfinder", label: "Scan a barcode", kind: .primary, action: viewModel.scanTapped)
        }
        .padding(.leading, 18)
        .padding(.trailing, 5)
        .padding(.vertical, 5)
        .background(Color.card, in: Capsule())
        .overlay(Capsule().strokeBorder(searchFocused ? Color.violet : .clear, lineWidth: 1.5))
        .contentShape(Capsule())
        .onTapGesture { searchFocused = true }
    }

    @ViewBuilder
    private var results: some View {
        let matches = viewModel.recents.filter { $0.name.localizedCaseInsensitiveContains(query) }
        if !matches.isEmpty {
            sectionTitle("Recent")
            ForEach(matches, content: recentCard)
        }
        if !viewModel.basicResults.isEmpty {
            sectionTitle("Basic foods", note: "per 100 g")
            ForEach(viewModel.basicResults.prefix(showsAllBasic ? .max : 5), content: resultCard)
            if !showsAllBasic, viewModel.basicResults.count > 5 {
                Button("Show more basic foods") { withAnimation { showsAllBasic = true } }
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(Color.violet)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
        }
        packagedFoods(nothingElse: matches.isEmpty && viewModel.basicResults.isEmpty)
        manualRow
    }

    @ViewBuilder
    private func packagedFoods(nothingElse: Bool) -> some View {
        switch viewModel.packagedState {
        case .searching:
            ProgressView("Searching packaged foods")
                .foregroundStyle(Color.inkOnGlow)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
        case .loaded where !viewModel.packagedResults.isEmpty:
            sectionTitle("Packaged foods", note: "per 100 g")
            ForEach(viewModel.packagedResults, content: resultCard)
        case .loaded:
            message(nothingElse ? "Nothing found" : "No packaged foods found",
                    detail: "Check the spelling, or enter it manually.")
        case .offline:
            message("You're offline", detail: "Packaged foods need internet. Basic foods still work.", canRetry: true)
        case .failed:
            message("Couldn't load packaged foods", detail: "Basic foods still work. Please try again in a moment.", canRetry: true)
        }
    }

    private func message(_ title: String, detail: String, canRetry: Bool = false) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.headline)
                .foregroundStyle(Color.ink)
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(Color.inkOnGlow)
            if canRetry {
                Button("Try again") { retry += 1 }
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(Color.violet)
                    .frame(minWidth: 88, minHeight: 44)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(24)
    }

    private func resultCard(_ pick: FoodPick) -> some View {
        FoodPickCard(pick: pick, style: .searchResult, onOpen: { path = [.amount(pick)] })
    }

    private func recentCard(_ pick: FoodPick) -> some View {
        FoodPickCard(pick: pick, style: .recent,
                     justAdded: viewModel.lastAdded?.pickID == pick.id,
                     onOpen: { path = [.amount(pick)] },
                     onQuickAdd: { withAnimation { viewModel.add(pick, grams: pick.suggestedGrams) } })
    }

    private func sectionTitle(_ title: String, note: String? = nil) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color.ink)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if let note {
                Text(note)
                    .font(.subheadline)
                    .foregroundStyle(Color.inkOnGlow)
            }
        }
        .padding(.horizontal, 4)
        .padding(.top, 10)
    }

    // MARK: - Other ways to add

    private var manualRow: some View {
        wayToAdd(icon: "pencil", title: "Enter it manually", detail: "Can't find it? Copy the label") { path = [.manual()] }
            .padding(.horizontal, 14)
            .background(Color.quietCard, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var firstFood: some View {
        VStack(spacing: 24) {
            VStack(spacing: 8) {
                Image(systemName: "fork.knife")
                    .font(.system(size: 30, weight: .medium))
                    .foregroundStyle(Color.violet)
                    .frame(width: 80, height: 80)
                    .background(Color.violetSoft, in: Circle())
                    .padding(.bottom, 8)
                    .accessibilityHidden(true)
                Text("Add your first food")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(Color.ink)
                Text("Foods you add show up here, ready to log again in one tap.")
                    .font(.callout)
                    .foregroundStyle(Color.inkSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 32)
            .padding(.top, 32)

            VStack(spacing: 0) {
                wayToAdd(icon: "magnifyingglass", title: "Search", detail: "Basic foods work offline") { searchFocused = true }
                Divider().overlay(Color.hairline)
                wayToAdd(icon: "barcode.viewfinder", title: "Scan a barcode", detail: "For packaged food", action: viewModel.scanTapped)
                Divider().overlay(Color.hairline)
                wayToAdd(icon: "pencil", title: "Enter it manually", detail: "Copy the numbers from a label") { path = [.manual()] }
            }
            .padding(.horizontal, 14)
            .lilacCard()
        }
        .frame(maxWidth: .infinity)
    }

    private func wayToAdd(icon: String, title: String, detail: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(Color.ink)
                    .frame(width: 40, height: 40)
                    .background(Color.screenBackground, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(Color.ink)
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(Color.inkSecondary)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.inkSecondary)
            }
            .padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}
