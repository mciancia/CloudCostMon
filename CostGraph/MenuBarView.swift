import SwiftUI

struct MenuBarView: View {
    @ObservedObject var costManager: CostManager
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Scaleway Costs")
                .font(.headline)

            Divider()

            if !KeychainManager.hasCredentials {
                Text("No credentials configured")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("Click Settings to add your API key")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text("This Month")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    HStack {
                        Text(costManager.formattedCost)
                            .font(.system(size: 24, weight: .semibold))

                        if costManager.isLoading {
                            ProgressView()
                                .scaleEffect(0.6)
                        }
                    }
                }

                if let error = costManager.error {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if costManager.lastUpdated != nil {
                    Text("Updated \(costManager.lastUpdatedFormatted)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Divider()

            Button("Refresh") {
                Task {
                    await costManager.refresh()
                }
            }
            .disabled(costManager.isLoading || !KeychainManager.hasCredentials)

            Button("Settings...") {
                openWindow(id: "settings")
            }

            Divider()

            Button("Quit CostGraph") {
                NSApplication.shared.terminate(nil)
            }
        }
        .padding()
        .frame(width: 220)
    }
}
