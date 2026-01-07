import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var costManager: CostManager

    @State private var secretKey: String = ""
    @State private var organizationId: String = ""
    @State private var showingSecretKey = false
    @State private var isSaving = false
    @State private var saveError: String?

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    HStack {
                        if showingSecretKey {
                            TextField("Secret Key", text: $secretKey)
                                .textFieldStyle(.roundedBorder)
                        } else {
                            SecureField("Secret Key", text: $secretKey)
                                .textFieldStyle(.roundedBorder)
                        }
                        Button {
                            showingSecretKey.toggle()
                        } label: {
                            Image(systemName: showingSecretKey ? "eye.slash" : "eye")
                        }
                        .buttonStyle(.borderless)
                    }

                    TextField("Organization ID", text: $organizationId)
                        .textFieldStyle(.roundedBorder)
                } header: {
                    Text("Scaleway API Credentials")
                }

                Section {
                    Text("You can find your API credentials in the Scaleway console under IAM > API Keys.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Link("Open Scaleway Console", destination: URL(string: "https://console.scaleway.com/iam/api-keys")!)
                        .font(.caption)
                }
            }
            .formStyle(.grouped)

            if let error = saveError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(.horizontal)
            }

            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button("Save") {
                    save()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(secretKey.isEmpty || organizationId.isEmpty || isSaving)
            }
            .padding()
        }
        .frame(width: 400, height: 280)
        .onAppear {
            loadExisting()
        }
    }

    private func loadExisting() {
        secretKey = KeychainManager.get(key: .apiSecretKey) ?? ""
        organizationId = KeychainManager.get(key: .organizationId) ?? ""
    }

    private func save() {
        isSaving = true
        saveError = nil

        print("[CostGraph] Saving credentials...")
        let secretSaved = KeychainManager.save(key: .apiSecretKey, value: secretKey)
        let orgSaved = KeychainManager.save(key: .organizationId, value: organizationId)
        print("[CostGraph] Secret saved: \(secretSaved), Org saved: \(orgSaved)")

        if secretSaved && orgSaved {
            costManager.credentialsUpdated()
            dismiss()
        } else {
            saveError = "Failed to save credentials to Keychain"
            print("[CostGraph] Failed to save to Keychain")
        }

        isSaving = false
    }
}
