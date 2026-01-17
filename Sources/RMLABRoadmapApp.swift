import SwiftUI

@main
struct RMLABRoadmapApp: App {
    @StateObject private var roadmapStore = RoadmapStore()
    @StateObject private var chatService = ChatService()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(roadmapStore)
                .environmentObject(chatService)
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
        }
    }
}

extension Notification.Name {
    static let newCard = Notification.Name("newCard")
    static let showAPIKeySettings = Notification.Name("showAPIKeySettings")
}
