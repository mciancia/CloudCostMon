import Foundation
import Combine

@MainActor
class CostManager: ObservableObject {
    @Published var currentCost: Double?
    @Published var currency: String = "EUR"
    @Published var lastUpdated: Date?
    @Published var isLoading = false
    @Published var error: String?

    private let scalewayService = ScalewayService()
    private var refreshTimer: Timer?
    private let refreshInterval: TimeInterval = 15 * 60 // 15 minutes

    var formattedCost: String {
        guard let cost = currentCost else { return "--" }
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSNumber(value: cost)) ?? "--"
    }

    var menuBarLabel: String {
        guard let cost = currentCost else { return "--" }
        let symbol = currencySymbol(for: currency)
        return String(format: "%@%.2f", symbol, cost)
    }

    var lastUpdatedFormatted: String {
        guard let date = lastUpdated else { return "Never" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }

    init() {
        if KeychainManager.hasCredentials {
            startAutoRefresh()
            Task {
                await refresh()
            }
        }
    }

    func refresh() async {
        guard KeychainManager.hasCredentials else {
            error = "Please configure API credentials in Settings"
            print("[CostGraph] No credentials found")
            return
        }

        print("[CostGraph] Starting refresh...")
        isLoading = true
        error = nil

        do {
            let result = try await scalewayService.fetchCurrentMonthConsumption()
            currentCost = result.totalCost
            currency = result.currency
            lastUpdated = result.updatedAt
            print("[CostGraph] Success! Cost: \(result.totalCost) \(result.currency)")
        } catch {
            self.error = error.localizedDescription
            print("[CostGraph] Error: \(error)")
        }

        isLoading = false
    }

    func startAutoRefresh() {
        stopAutoRefresh()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: refreshInterval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                await self?.refresh()
            }
        }
    }

    func stopAutoRefresh() {
        refreshTimer?.invalidate()
        refreshTimer = nil
    }

    func credentialsUpdated() {
        print("[CostGraph] Credentials updated, hasCredentials: \(KeychainManager.hasCredentials)")
        if KeychainManager.hasCredentials {
            startAutoRefresh()
            Task {
                await refresh()
            }
        } else {
            stopAutoRefresh()
            currentCost = nil
            lastUpdated = nil
        }
    }

    private func currencySymbol(for code: String) -> String {
        let locale = Locale.availableIdentifiers
            .map { Locale(identifier: $0) }
            .first { $0.currency?.identifier == code }
        return locale?.currencySymbol ?? code
    }
}
