//
//  FoodSearchService.swift
//  NutriBuddyApp
//
//  Created by Lika Nozadze on 9/11/25.
//

import Foundation

class FoodSearchService {
    private let baseURL = "https://api.nal.usda.gov/fdc/v1"
    
    /// Returns nil when the key is missing, empty, or left unresolved as "$(FDC_API_KEY)"
    /// (e.g. Config.xcconfig is absent), so search degrades instead of crashing the app.
    private var apiKey: String? {
        guard let key = Bundle.main.infoDictionary?["FDC_API_KEY"] as? String else { return nil }
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.hasPrefix("$(") else { return nil }
        return trimmed
    }

    enum SearchError: Error {
        case offline
        case failed
    }

    /// Finds packaged foods. Basic foods are in the app: see `BasicFoodStore`.
    func searchPackagedFoods(query: String) async throws -> [APIFood] {
        guard !query.isEmpty else { return [] }
        guard let apiKey else {
            print("FoodSearchService: FDC_API_KEY is missing. Add it to Config.xcconfig to enable USDA search.")
            throw SearchError.failed
        }
        guard var urlComponents = URLComponents(string: "\(baseURL)/foods/search") else { throw SearchError.failed }

        // Without a sort order USDA puts the best matches first.
        urlComponents.queryItems = [
            URLQueryItem(name: "api_key", value: apiKey),
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "dataType", value: "Branded"),
            URLQueryItem(name: "requireAllWords", value: "true"),
            URLQueryItem(name: "pageSize", value: "20"),
            URLQueryItem(name: "pageNumber", value: "1")
        ]

        guard let url = urlComponents.url else { throw SearchError.failed }
        var request = URLRequest(url: url, timeoutInterval: 15)
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                print("Server error - Status code: \(httpResponse.statusCode)")
                throw SearchError.failed
            }
            return try JSONDecoder().decode(FoodSearchResponse.self, from: data).foods.filter(\.hasCalories)
        } catch let error as URLError where [.notConnectedToInternet, .networkConnectionLost, .dataNotAllowed].contains(error.code) {
            throw SearchError.offline
        } catch {
            // Only the kind of error: the full text can contain the address with the key.
            print("Error fetching foods: \(type(of: error)) \((error as NSError).code)")
            throw SearchError.failed
        }
    }
}
