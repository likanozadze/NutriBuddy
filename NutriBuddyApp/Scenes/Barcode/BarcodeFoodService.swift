//
//  BarcodeFoodService.swift
//  NutriBuddyApp
//
//  Created by Lika Nozadze on 9/13/25.
//

import Foundation

/// Looks products up in the Open Food Facts database.
struct BarcodeFoodService {
    /// Returns nil when the product isn't in the database. Throws when the
    /// database couldn't be reached.
    func fetchFoodInfo(barcode: String) async throws -> BarcodeFood? {
        guard let url = URL(string: "https://world.openfoodfacts.org/api/v0/product/\(barcode).json") else { return nil }

        let (data, response) = try await URLSession.shared.data(from: url)
        let status = (response as? HTTPURLResponse)?.statusCode
        if status == 404 { return nil }
        guard status == 200 else { throw URLError(.badServerResponse) }

        let result = try JSONDecoder().decode(OpenFoodFactsResponse.self, from: data)
        guard result.status == 1, let product = result.product else { return nil }
        return BarcodeFood(from: product)
    }
}
