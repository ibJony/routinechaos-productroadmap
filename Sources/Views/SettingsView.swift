import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) var dismiss
    @State private var apiKey: String = ""
    @State private var showAPIKey = false
    @State private var saveStatus: SaveStatus = .none
    @State private var importPath: String = ""

    // Supabase settings
    @State private var supabaseURL: String = ""
    @State private var supabaseAnonKey: String = ""
    @State private var showAnonKey = false

    // Appearance
    @AppStorage("appAppearance") private var appAppearance: AppAppearance = .system

    @EnvironmentObject var roadmapStore: RoadmapStore
    @EnvironmentObject var authService: AuthService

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
                                        .textFieldStyle(.roundedBorder)
                                        .font(.system(.body, design: .monospaced))
                                } else {
                                    SecureField("sk-ant-...", text: $apiKey)
                                        .textFieldStyle(.roundedBorder)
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

                // Appearance Tab
                Form {
                    Section {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Appearance")
                                .font(.headline)

                            Text("Choose how the app looks. Select System to follow your Mac's appearance setting.")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            Picker("Appearance", selection: $appAppearance) {
                                ForEach(AppAppearance.allCases, id: \.self) { appearance in
                                    Text(appearance.rawValue).tag(appearance)
                                }
                            }
                            .pickerStyle(.segmented)

                            HStack(spacing: 20) {
                                AppearancePreview(mode: .light, isSelected: appAppearance == .light)
                                AppearancePreview(mode: .dark, isSelected: appAppearance == .dark)
                                AppearancePreview(mode: .system, isSelected: appAppearance == .system)
                            }
                            .padding(.top, 8)
                        }
                        .padding(.vertical, 8)
                    }
                }
                .formStyle(.grouped)
                .tabItem {
                    Label("Appearance", systemImage: "paintbrush")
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
                                    .textFieldStyle(.roundedBorder)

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

                // Account Tab
                Form {
                    Section {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Account")
                                .font(.headline)

                            if authService.isAuthenticated, let user = authService.currentUser {
                                HStack {
                                    Image(systemName: "person.circle.fill")
                                        .font(.system(size: 40))
                                        .foregroundStyle(.tint)

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(user.email)
                                            .font(.system(size: 14, weight: .medium))
                                        Text("Signed in")
                                            .font(.system(size: 12))
                                            .foregroundColor(.green)
                                    }

                                    Spacer()

                                    Button("Sign Out") {
                                        Task {
                                            await authService.signOut()
                                            dismiss()
                                        }
                                    }
                                    .foregroundColor(.red)
                                }
                                .padding(.vertical, 8)
                            } else {
                                Text("Not signed in")
                                    .foregroundColor(.secondary)
                            }

                            Divider()

                            Text("Supabase Configuration")
                                .font(.headline)

                            Text("Configure your Supabase project for authentication.")
                                .font(.caption)
                                .foregroundColor(.secondary)

                            VStack(alignment: .leading, spacing: 8) {
                                Text("Project URL")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(.secondary)
                                TextField("https://xxxxx.supabase.co", text: $supabaseURL)
                                    .textFieldStyle(.roundedBorder)
                            }

                            VStack(alignment: .leading, spacing: 8) {
                                Text("Anon / Public Key")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(.secondary)
                                HStack {
                                    if showAnonKey {
                                        TextField("eyJhbGciOiJIUzI1NiIs...", text: $supabaseAnonKey)
                                            .textFieldStyle(.roundedBorder)
                                            .font(.system(.body, design: .monospaced))
                                    } else {
                                        SecureField("eyJhbGciOiJIUzI1NiIs...", text: $supabaseAnonKey)
                                            .textFieldStyle(.roundedBorder)
                                    }
                                    Button(action: { showAnonKey.toggle() }) {
                                        Image(systemName: showAnonKey ? "eye.slash" : "eye")
                                    }
                                    .buttonStyle(.borderless)
                                }
                            }

                            HStack {
                                Button("Save Configuration") {
                                    saveSupabaseConfig()
                                }
                                .disabled(supabaseURL.isEmpty || supabaseAnonKey.isEmpty)

                                Spacer()

                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(authService.isConfigured ? Color.green : Color.red)
                                        .frame(width: 8, height: 8)
                                    Text(authService.isConfigured ? "Configured" : "Not configured")
                                        .font(.system(size: 12))
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .padding(.vertical, 8)
                    }
                }
                .formStyle(.grouped)
                .tabItem {
                    Label("Account", systemImage: "person.crop.circle")
                }

                // Organizations Tab
                OrganizationListView()
                    .tabItem {
                        Label("Organizations", systemImage: "building.2")
                    }

                // About Tab
                Form {
                    Section {
                        VStack(spacing: 16) {
                            Image(systemName: "map")
                                .font(.system(size: 64))
                                .foregroundStyle(.tint)

                            Text("Product Roadmap Platform")
                                .font(.title2)
                                .fontWeight(.bold)

                            Text("by RoutineChaos")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            Text("Version 1.0")
                                .foregroundStyle(.secondary)

                            Divider()

                            Text("A native macOS app for planning, tracking, and shipping product initiatives through structured stages.")
                                .multilineTextAlignment(.center)
                                .foregroundStyle(.secondary)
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
        .frame(width: 550, height: 500)
        .onAppear {
            loadAPIKey()
            loadSupabaseConfig()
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

    private func loadSupabaseConfig() {
        supabaseURL = authService.supabaseURL
        supabaseAnonKey = authService.supabaseAnonKey
    }

    private func saveSupabaseConfig() {
        authService.supabaseURL = supabaseURL
        authService.supabaseAnonKey = supabaseAnonKey
        ToastManager.shared.showSuccess("Supabase configuration saved")
    }
}

// MARK: - Appearance Preview

struct AppearancePreview: View {
    let mode: AppAppearance
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 8)
                .fill(backgroundColor)
                .frame(width: 80, height: 50)
                .overlay(
                    VStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(cardColor)
                            .frame(width: 60, height: 12)
                        RoundedRectangle(cornerRadius: 2)
                            .fill(cardColor)
                            .frame(width: 60, height: 12)
                    }
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
                )

            Text(mode.rawValue)
                .font(.caption)
                .foregroundStyle(isSelected ? .primary : .secondary)
        }
    }

    private var backgroundColor: Color {
        switch mode {
        case .light: return Color(white: 0.95)
        case .dark: return Color(white: 0.15)
        case .system: return Color(NSColor.windowBackgroundColor)
        }
    }

    private var cardColor: Color {
        switch mode {
        case .light: return Color.white
        case .dark: return Color(white: 0.25)
        case .system: return Color(NSColor.controlBackgroundColor)
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(RoadmapStore())
        .environmentObject(AuthService.shared)
}
