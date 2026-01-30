import SwiftUI

// MARK: - Appearance Setting

enum AppAppearance: String, CaseIterable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

@main
struct ProductRoadmapApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var authService = AuthService.shared
    @StateObject private var roadmapStore = RoadmapStore()
    @StateObject private var chatService = ChatService()
    @AppStorage("appAppearance") private var appAppearance: AppAppearance = .system

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(authService)
                .environmentObject(roadmapStore)
                .environmentObject(chatService)
                .preferredColorScheme(appAppearance.colorScheme)
        }
        .windowStyle(.automatic)
        .defaultSize(width: 1400, height: 900)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Card") {
                    NotificationCenter.default.post(name: .newCard, object: nil)
                }
                .keyboardShortcut("n", modifiers: .command)
            }
            CommandGroup(after: .appSettings) {
                Button("API Key Settings...") {
                    NotificationCenter.default.post(name: .showAPIKeySettings, object: nil)
                }
                .keyboardShortcut(",", modifiers: .command)
            }
        }

        Settings {
            SettingsView()
                .environmentObject(roadmapStore)
                .environmentObject(authService)
                .preferredColorScheme(appAppearance.colorScheme)
        }
    }
}

// MARK: - App Delegate for proper window activation

class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Set activation policy to regular app (not accessory or background)
        NSApp.setActivationPolicy(.regular)

        // Activate and bring to front
        NSApp.activate(ignoringOtherApps: true)

        // Make the main window key after a brief delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            NSApp.windows.first?.makeKeyAndOrderFront(nil)
        }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        // Ensure window is key when app becomes active
        NSApp.windows.first?.makeKeyAndOrderFront(nil)
    }
}

// MARK: - Root View (handles auth routing)

struct RootView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var roadmapStore: RoadmapStore
    @AppStorage("useOfflineMode") private var useOfflineMode: Bool = true

    private var shouldShowMainApp: Bool {
        // Show main app if: offline mode enabled OR user is authenticated
        useOfflineMode || authService.isAuthenticated
    }

    var body: some View {
        Group {
            if shouldShowMainApp {
                ContentView()
                    .onAppear {
                        // Reload data when user changes
                        roadmapStore.loadProjects()
                    }
            } else {
                AuthView()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: shouldShowMainApp)
    }
}

extension Notification.Name {
    static let newCard = Notification.Name("newCard")
    static let showAPIKeySettings = Notification.Name("showAPIKeySettings")
}
