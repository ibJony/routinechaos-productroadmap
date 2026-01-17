import SwiftUI

enum ViewTab: String, CaseIterable {
    case roadmap = "Roadmap"
    case ideas = "Ideas"
    case compost = "Compost"
}

struct ContentView: View {
    @EnvironmentObject var roadmapStore: RoadmapStore
    @EnvironmentObject var chatService: ChatService
    @State private var selectedTab: ViewTab = .roadmap
    @State private var showChat = false
    @State private var showSettings = false
    @State private var showImportSheet = false

    var body: some View {
        ZStack {
            // Main content
            VStack(spacing: 0) {
                // Header
                headerView

                // Tab content
                tabContent
            }
            .background(
                LinearGradient(
                    colors: [Theme.background, Theme.backgroundGradientEnd],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )

            // Chat panel overlay
            if showChat {
                HStack {
                    Spacer()
                    ChatPanelView(isShowing: $showChat)
                        .frame(width: 450)
                        .transition(.move(edge: .trailing))
                }
            }
        }
        .sheet(isPresented: $roadmapStore.isEditing) {
            if let card = roadmapStore.selectedCard {
                CardEditorWindowView(card: card)
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .sheet(isPresented: $showImportSheet) {
            ImportExportView()
        }
        .onReceive(NotificationCenter.default.publisher(for: .newCard)) { _ in
            roadmapStore.addCard(to: currentStageForNewCard)
        }
        .onReceive(NotificationCenter.default.publisher(for: .showAPIKeySettings)) { _ in
            showSettings = true
        }
    }

    private var currentStageForNewCard: CardStage {
        switch selectedTab {
        case .roadmap: return .exploration
        case .ideas: return .ideas
        case .compost: return .compost
        }
    }

    private var headerView: some View {
        HStack {
            Text("RMLAB Product Roadmap")
                .font(.system(size: 28, weight: .bold, design: .default))
                .foregroundColor(.white)

            Spacer()

            // Header buttons
            HStack(spacing: 12) {
                Button(action: { withAnimation(.spring()) { showChat.toggle() } }) {
                    Label("AI Assistant", systemImage: "message.fill")
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                }
                .buttonStyle(HeaderButtonStyle())

                Button(action: { showImportSheet = true }) {
                    Label("Export", systemImage: "square.and.arrow.up")
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                }
                .buttonStyle(HeaderButtonStyle())

                Button(action: { showSettings = true }) {
                    Image(systemName: "gear")
                        .padding(8)
                }
                .buttonStyle(HeaderButtonStyle())
            }

            Spacer()

            // Navigation tabs
            HStack(spacing: 12) {
                ForEach(ViewTab.allCases, id: \.self) { tab in
                    Button(action: { selectedTab = tab }) {
                        Text(tab.rawValue)
                            .font(.system(size: 16, weight: .semibold))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(TabButtonStyle(isSelected: selectedTab == tab))
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 20)
        .background(Theme.richPlum)
    }

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .roadmap:
            RoadmapView()
        case .ideas:
            SingleColumnView(stage: .ideas, title: "Ideas", buttonTitle: "+ Add Idea")
        case .compost:
            SingleColumnView(stage: .compost, title: "Compost", showAddButton: false)
        }
    }
}

struct HeaderButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(.white)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.white.opacity(configuration.isPressed ? 0.25 : 0.1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.white.opacity(0.2), lineWidth: 2)
            )
    }
}

struct TabButtonStyle: ButtonStyle {
    let isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(isSelected ? Theme.richPlum : .white)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ? Color.white : Color.white.opacity(configuration.isPressed ? 0.25 : 0.1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? Color.white : Color.white.opacity(0.2), lineWidth: 2)
            )
    }
}

#Preview {
    ContentView()
        .environmentObject(RoadmapStore())
        .environmentObject(ChatService())
}
