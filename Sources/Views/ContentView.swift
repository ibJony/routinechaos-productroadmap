import SwiftUI

enum ViewTab: String, CaseIterable {
    case roadmap = "Roadmap"
    case ideas = "Ideas"
    case strategicPriorities = "Strategic Priorities"
    case okrs = "OKRs"
    case dashboard = "Dashboard"
    case compost = "Compost"
}

struct ContentView: View {
    @EnvironmentObject var roadmapStore: RoadmapStore
    @EnvironmentObject var chatService: ChatService
    @ObservedObject var authService = AuthService.shared
    @State private var selectedTab: ViewTab = .roadmap
    @State private var showChat = false
    @State private var showSettings = false
    @State private var showImportSheet = false
    @State private var showingProjectDashboard = true  // Start on dashboard
    @AppStorage("hasSeenWelcome") private var hasSeenWelcome = false

    // Show welcome if no projects
    private var shouldShowWelcome: Bool {
        roadmapStore.projects.isEmpty
    }

    var body: some View {
        ZStack {
            if shouldShowWelcome {
                // Welcome view for first-time users
                WelcomeView(onDismiss: {
                    hasSeenWelcome = true
                })
            } else if showingProjectDashboard {
                // Project dashboard / landing page
                ProjectDashboardView(
                    onSelectProject: { project in
                        roadmapStore.selectProject(project)
                        withAnimation(.easeInOut(duration: 0.3)) {
                            showingProjectDashboard = false
                        }
                    },
                    onShowSettings: { showSettings = true }
                )
            } else {
                // Main content (roadmap view)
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
        }
        .withToasts()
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
            hasSeenWelcome = true
            if showingProjectDashboard {
                showingProjectDashboard = false
            }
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
        case .strategicPriorities: return .exploration
        case .okrs: return .exploration
        case .dashboard: return .exploration
        case .compost: return .compost
        }
    }

    private var headerView: some View {
        HStack(spacing: 16) {
            // Back button
            Button {
                withAnimation(.easeInOut(duration: 0.3)) {
                    showingProjectDashboard = true
                }
            } label: {
                Label("Projects", systemImage: "chevron.left")
            }
            .buttonStyle(.bordered)

            // Project name
            if let project = roadmapStore.selectedProject {
                HStack(spacing: 8) {
                    Circle()
                        .fill(Color(hex: project.colorHex) ?? .accentColor)
                        .frame(width: 12, height: 12)
                    Text(project.name)
                        .font(.title2)
                        .fontWeight(.semibold)
                }
            }

            Spacer()

            // Navigation tabs (Picker style)
            Picker("View", selection: $selectedTab) {
                ForEach(ViewTab.allCases, id: \.self) { tab in
                    Label(tab.rawValue, systemImage: tabIconName(for: tab))
                        .tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 520)

            Spacer()

            // Action buttons
            HStack(spacing: 8) {
                Button {
                    withAnimation(.spring()) { showChat.toggle() }
                } label: {
                    Label("AI Assistant", systemImage: showChat ? "message.fill" : "message")
                }
                .buttonStyle(.bordered)
                .tint(showChat ? .accentColor : nil)

                Button {
                    showImportSheet = true
                } label: {
                    Label("Export", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.bordered)

                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gear")
                }
                .buttonStyle(.bordered)

                // User profile menu
                UserProfileMenu()
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.bar)
    }

    private func tabIconName(for tab: ViewTab) -> String {
        switch tab {
        case .roadmap: return "rectangle.split.3x1"
        case .ideas: return "lightbulb"
        case .strategicPriorities: return "flag.fill"
        case .okrs: return "target"
        case .dashboard: return "chart.bar.xaxis"
        case .compost: return "leaf"
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .roadmap:
            RoadmapView()
        case .ideas:
            SingleColumnView(stage: .ideas, title: "Ideas", buttonTitle: "Add Idea")
        case .strategicPriorities:
            StrategicPrioritiesView()
        case .okrs:
            OKRListView()
        case .dashboard:
            LeadershipDashboardView()
        case .compost:
            SingleColumnView(stage: .compost, title: "Compost", showAddButton: false)
        }
    }
}

// MARK: - User Profile Menu

struct UserProfileMenu: View {
    @ObservedObject var authService = AuthService.shared

    var body: some View {
        Menu {
            if let user = authService.currentUser {
                Section {
                    Label(user.email, systemImage: "person.circle")
                }
            }

            Divider()

            Button(role: .destructive) {
                Task {
                    await authService.signOut()
                }
            } label: {
                Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
            }
        } label: {
            Label(userInitials, systemImage: "person.crop.circle")
                .labelStyle(.iconOnly)
        }
        .menuStyle(.borderlessButton)
    }

    private var userInitials: String {
        guard let email = authService.currentUser?.email else { return "?" }
        let parts = email.split(separator: "@")
        if let name = parts.first {
            return String(name.prefix(2).uppercased())
        }
        return "?"
    }
}

#Preview {
    ContentView()
        .environmentObject(RoadmapStore())
        .environmentObject(ChatService())
}
