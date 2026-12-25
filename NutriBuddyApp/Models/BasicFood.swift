//
//  BasicFood.swift
//  NutriBuddyApp
//

import Foundation

/// A food from the USDA list that ships with the app, so it is found without internet.
struct BasicFood: Sendable {
    let id: Int
    let name: String
    let caloriesPer100g: Double
    let proteinPer100g: Double
    let carbsPer100g: Double
    let fatPer100g: Double
    /// Nil when USDA has no number for it, which is not the same as 0.
    let fiberPer100g: Double?
    let sugarPer100g: Double

    /// Everyday foods have a low value and are shown first.
    fileprivate let order: Double
    /// The words of the name, then other words the food can be found by.
    fileprivate let words: [String]
    /// How many words come before the first comma: 1 in "Bananas, raw".
    fileprivate let firstPartCount: Int
}

/// Searches the basic foods. The file is made by Tools/make_basic_foods.py.
actor BasicFoodStore {
    static let shared = BasicFoodStore()

    private let url: URL?
    private var loaded: [BasicFood]?

    init(url: URL? = Bundle.main.url(forResource: "BasicFoods", withExtension: "tsv")) {
        self.url = url
    }

    func search(_ text: String, limit: Int = 30) -> [BasicFood] {
        let query = Self.words(in: text)
        guard !query.isEmpty else { return [] }
        var matches: [(food: BasicFood, score: Double)] = []
        for food in foods() {
            if let score = Self.score(food, for: query) { matches.append((food, score)) }
        }
        matches.sort { $0.score == $1.score ? $0.food.name < $1.food.name : $0.score < $1.score }
        return matches.prefix(limit).map(\.food)
    }

    // MARK: - Matching

    /// Lower is better. Nil when a word of the search is not in the food.
    private static func score(_ food: BasicFood, for query: [String]) -> Double? {
        var score = food.order
        var matchesFirstPart = true
        for word in query {
            var best: Double?
            for (index, candidate) in food.words.enumerated() where candidate.hasPrefix(word) {
                // Whole words beat beginnings of words, and words early in the name beat later ones.
                let value = (candidate == word ? 0 : 8) + Double(min(index, 8)) * 1.5
                if value < best ?? .infinity { best = value }
            }
            guard let best else { return nil }
            score += best
            if !food.words.prefix(food.firstPartCount).contains(word) { matchesFirstPart = false }
        }
        // "Bananas, raw" is the food itself; "Banana chips" only contains it.
        if matchesFirstPart, food.firstPartCount == query.count { score -= 8 }
        return score
    }

    /// Lowercase words without accents, in the singular, so "eggs" finds "Egg".
    private static func words(in text: String) -> [String] {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US"))
            .split { !$0.isLetter && !$0.isNumber && $0 != "%" }
            .map { singular(String($0)) }
    }

    private static func singular(_ word: String) -> String {
        guard word.count > 3 else { return word }
        // "berry" and "berries", "cookie" and "cookies" all end up the same.
        if word.count > 4 {
            if word.hasSuffix("ies") { return word.dropLast(3) + "i" }
            if word.hasSuffix("ie") { return word.dropLast(2) + "i" }
            if word.hasSuffix("y") { return word.dropLast() + "i" }
            if ["oes", "ches", "shes", "xes"].contains(where: word.hasSuffix) { return String(word.dropLast(2)) }
        }
        return word.hasSuffix("s") && !word.hasSuffix("ss") ? String(word.dropLast()) : word
    }

    // MARK: - Loading

    private func foods() -> [BasicFood] {
        if let loaded { return loaded }
        guard let url, let text = try? String(contentsOf: url, encoding: .utf8) else {
            assertionFailure("BasicFoods.tsv is missing or unreadable")
            loaded = []
            return []
        }
        let foods = text.split(separator: "\n").compactMap(Self.food)
        loaded = foods
        return foods
    }

    private static func food(from line: Substring) -> BasicFood? {
        let columns = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
        guard columns.count == 10, let id = Int(columns[0]) else { return nil }
        // Only fiber, the second to last column, may be empty.
        let fiber = Double(columns[8])
        let numbers = (columns[3...7] + [columns[9]]).compactMap(Double.init)
        guard numbers.count == 6 else { return nil }
        let name = columns[1]
        return BasicFood(
            id: id,
            name: name,
            caloriesPer100g: numbers[1],
            proteinPer100g: numbers[2],
            carbsPer100g: numbers[3],
            fatPer100g: numbers[4],
            fiberPer100g: fiber,
            sugarPer100g: numbers[5],
            order: numbers[0],
            words: words(in: name) + words(in: columns[2]),
            firstPartCount: words(in: String(name.prefix { $0 != "," })).count
        )
    }
}
