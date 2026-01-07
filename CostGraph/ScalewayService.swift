import Foundation

struct ConsumptionResponse: Codable {
    let consumptions: [ConsumptionItem]
    let updatedAt: String?

    enum CodingKeys: String, CodingKey {
        case consumptions
        case updatedAt = "updated_at"
    }
}

struct ConsumptionItem: Codable {
    let value: ConsumptionValue
    let productName: String?
    let categoryName: String?
    let projectId: String?

    enum CodingKeys: String, CodingKey {
        case value
        case productName = "product_name"
        case categoryName = "category_name"
        case projectId = "project_id"
    }
}

struct ConsumptionValue: Codable {
    let currencyCode: String
    let units: Int64
    let nanos: Int32

    enum CodingKeys: String, CodingKey {
        case currencyCode = "currency_code"
        case units
        case nanos
    }

    var decimalValue: Double {
        Double(units) + Double(nanos) / 1_000_000_000
    }
}

enum ScalewayError: LocalizedError {
    case missingCredentials
    case invalidURL
    case networkError(Error)
    case invalidResponse
    case apiError(Int, String)

    var errorDescription: String? {
        switch self {
        case .missingCredentials:
            return "Missing API credentials. Please configure in Settings."
        case .invalidURL:
            return "Invalid API URL"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .invalidResponse:
            return "Invalid response from server"
        case .apiError(let code, let message):
            return "API error (\(code)): \(message)"
        }
    }
}

struct CostResult {
    let totalCost: Double
    let currency: String
    let updatedAt: Date?
}

actor ScalewayService {
    private let baseURL = "https://api.scaleway.com/billing/v2beta1"

    func fetchCurrentMonthConsumption() async throws -> CostResult {
        guard let secretKey = KeychainManager.get(key: .apiSecretKey),
              let organizationId = KeychainManager.get(key: .organizationId) else {
            throw ScalewayError.missingCredentials
        }

        var components = URLComponents(string: "\(baseURL)/consumptions")
        components?.queryItems = [
            URLQueryItem(name: "organization_id", value: organizationId)
        ]

        guard let url = components?.url else {
            throw ScalewayError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(secretKey, forHTTPHeaderField: "X-Auth-Token")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw ScalewayError.networkError(error)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ScalewayError.invalidResponse
        }

        if httpResponse.statusCode != 200 {
            let message = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw ScalewayError.apiError(httpResponse.statusCode, message)
        }

        let decoder = JSONDecoder()
        let consumptionResponse = try decoder.decode(ConsumptionResponse.self, from: data)

        var totalCost = 0.0
        var currency = "EUR"

        for item in consumptionResponse.consumptions {
            totalCost += item.value.decimalValue
            currency = item.value.currencyCode
        }

        return CostResult(
            totalCost: totalCost,
            currency: currency,
            updatedAt: Date()
        )
    }
}
