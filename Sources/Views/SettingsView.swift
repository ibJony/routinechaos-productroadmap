import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) var dismiss
    @State private var apiKey: String = ""
    @State private var showAPIKey = false
    @State private var saveStatus: SaveStatus = .none
    @State private var importPath: String = ""

    @EnvironmentObject var roadmapStore: RoadmapStore

    enum SaveStatus {
        case none
        case saved
        case error(String)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header with close button
            HStack {
                Text("Settings")
                    .font(.system(size: 20, weight: .bold))

                Spacer()

                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.escape, modifiers: [])
            }
            .padding()
            .background(Color(NSColor.windowBackgroundColor))

            TabView {
                // API Key Tab
                Form {
                    Section {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Anthropic API Key")
                                .font(.headline)

                            Text("Your API key is stored securely in the macOS Keychain.")
                                .font(.caption)
                                .foregroundColor(.secondary)

                            HStack {
                                if showAPIKey {
                                    TextField("sk-ant-...", text: $apiKey)
                                        .textFieldStyle(.plain)
                                        .font(.system(.body, design: .monospaced))
                                        .padding(8)
                                        .background(Color.white)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 6)
                                                .stroke(Theme.richPlum, lineWidth: 2)
                                        )
                                } else {
                                    SecureField("sk-ant-...", text: $apiKey)
                                        .textFieldStyle(.plain)
                                        .padding(8)
                                        .background(Color.white)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 6)
                                                .stroke(Theme.richPlum, lineWidth: 2)
                                        )
                                }

                                Button(action: { showAPIKey.toggle() }) {
                                    Image(systemName: showAPIKey ? "eye.slash" : "eye")
                                }
                                .buttonStyle(.borderless)
                            }

                            HStack {
                                Button("Save API Key") {
                                    saveAPIKey()
                                }
                                .disabled(apiKey.trimmingCharacters(in: .whitespaces).isEmpty)

                                if KeychainService.shared.hasAPIKey() {
                                    Button("Delete API Key", role: .destructive) {
                                        deleteAPIKey()
                                    }
                                }

                                Spacer()

                                switch saveStatus {
                                case .saved:
                                    Label("Saved", systemImage: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                case .error(let message):
                                    Label(message, systemImage: "exclamationmark.triangle.fill")
                                        .foregroundColor(.red)
                                case .none:
                                    EmptyView()
                                }
                            }
                        }
                        .padding(.vertical, 8)
                    }
                }
                .formStyle(.grouped)
                .tabItem {
                    Label("API Key", systemImage: "key")
                }

                // Import Tab
                Form {
                    Section {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Import from Web App")
                                .font(.headline)

                            Text("Import existing cards from the web app's SQLite database.")
                                .font(.caption)
                                .foregroundColor(.secondary)

                            HStack {
                                TextField("Path to roadmap.db", text: $importPath)
                                    .textFieldStyle(.plain)
                                    .padding(8)
                                    .background(Color.white)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6)
                                            .stroke(Theme.richPlum, lineWidth: 2)
                                    )

                                Button("Browse...") {
                                    browseForDatabase()
                                }
                            }

                            Button("Import Database") {
                                importDatabase()
                            }
                            .disabled(importPath.isEmpty)

                            Divider()

                            Text("Default location:")
                                .font(.caption)
                                .foregroundColor(.secondary)

                            Text("~/rmlab-roadmap/backend/roadmap.db")
                                .font(.system(.caption, design: .monospaced))
                                .foregroundColor(.secondary)
                                .textSelection(.enabled)

                            Button("Use Default Path") {
                                let homeDir = FileManager.default.homeDirectoryForCurrentUser
                                importPath = homeDir.appendingPathComponent("rmlab-roadmap/backend/roadmap.db").path
                            }
                        }
                        .padding(.vertical, 8)
                    }
                }
                .formStyle(.grouped)
                .tabItem {
                    Label("Import", systemImage: "square.and.arrow.down")
                }

                // About Tab
                Form {
                    Section {
                        VStack(spacing: 16) {
                            Image(systemName: "map")
                                .font(.system(size: 64))
                                .foregroundColor(Theme.richPlum)

                            Text("RMLAB Product Roadmap")
                                .font(.title2)
                                .fontWeight(.bold)

                            Text("Version 1.0")
                                .foregroundColor(.secondary)

                            Divider()

                            Text("A native macOS app for managing product roadmap initiatives using the RMLAB framework.")
                                .multilineTextAlignment(.center)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 20)
                    }
                }
                .formStyle(.grouped)
                .tabItem {
                    Label("About", systemImage: "info.circle")
                }
            }
        }
        .frame(width: 500, height: 400)
        .onAppear {
            loadAPIKey()
        }
    }

    private func loadAPIKey() {
        if let key = KeychainService.shared.getAPIKey() {
            apiKey = key
        }
    }

    private func saveAPIKey() {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespaces)
        if KeychainService.shared.saveAPIKey(trimmedKey) {
            saveStatus = .saved
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                saveStatus = .none
            }
        } else {
            saveStatus = .error("Failed to save")
        }
    }

    private func deleteAPIKey() {
        if KeychainService.shared.deleteAPIKey() {
            apiKey = ""
            saveStatus = .saved
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                saveStatus = .none
            }
        } else {
            saveStatus = .error("Failed to delete")
        }
    }

    private func browseForDatabase() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.database]

        if panel.runModal() == .OK {
            importPath = panel.url?.path ?? ""
        }
    }

    private func importDatabase() {
        guard !importPath.isEmpty else { return }
        roadmapStore.importFromExistingWebApp(path: importPath)
    }
}

#Preview {
    SettingsView()
        .environmentObject(RoadmapStore())
}
