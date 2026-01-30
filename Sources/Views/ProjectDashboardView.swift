import SwiftUI

struct ProjectDashboardView: View {
    @EnvironmentObject var roadmapStore: RoadmapStore
    @ObservedObject var authService = AuthService.shared
    @ObservedObject var platformAdminService = PlatformAdminService.shared

    var onSelectProject: (Project) -> Void
    var onShowSettings: () -> Void

    @State private var showNewProjectSheet = false
    @State private var showOrganizationsSheet = false
    @State private var showPlatformAdminSheet = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Product Roadmap Platform")
                        .font(.title)
                        .fontWeight(.bold)
                    Text("by RoutineChaos")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                HStack(spacing: 12) {
                    // Platform Admin button (only for admins)
                    if platformAdminService.isPlatformAdmin {
                        Button {
                            showPlatformAdminSheet = true
                        } label: {
                            Label("Admin", systemImage: "person.badge.key")
                        }
                        .buttonStyle(.bordered)
                        .tint(.orange)
                    }

                    Button {
                        showOrganizationsSheet = true
                    } label: {
                        Label("Organizations", systemImage: "building.2")
                    }
                    .buttonStyle(.bordered)

                    Button {
                        onShowSettings()
                    } label: {
                        Image(systemName: "gear")
                    }
                    .buttonStyle(.bordered)

                    if authService.isAuthenticated {
                        UserProfileMenu()
                    }
                }
            }
            .padding(.horizontal, 32)
            .padding(.vertical, 20)
            .background(.bar)

            // Content
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Section header
                    HStack {
                        Text("Your Projects")
                            .font(.title2)
                            .fontWeight(.semibold)

                        Spacer()

                        Button {
                            showNewProjectSheet = true
                        } label: {
                            Label("New Project", systemImage: "plus")
                        }
                        .buttonStyle(.borderedProminent)
                    }

                    // Project grid
                    LazyVGrid(columns: [
                        GridItem(.adaptive(minimum: 280, maximum: 350), spacing: 20)
                    ], spacing: 20) {
                        ForEach(roadmapStore.projects) { project in
                            ProjectCardView(project: project) {
                                onSelectProject(project)
                            }
                        }
                    }
                }
                .padding(32)
            }
        }
        .sheet(isPresented: $showNewProjectSheet) {
            NewProjectSheet()
        }
        .sheet(isPresented: $showOrganizationsSheet) {
            OrganizationsSheet()
        }
        .sheet(isPresented: $showPlatformAdminSheet) {
            PlatformAdminView()
        }
    }
}

// MARK: - Organizations Sheet

struct OrganizationsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var organizationService = OrganizationService.shared
    @State private var selectedOrganization: Organization?
    @State private var showCreateSheet = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                if selectedOrganization != nil {
                    Button {
                        selectedOrganization = nil
                    } label: {
                        Label("Back", systemImage: "chevron.left")
                    }
                    .buttonStyle(.bordered)
                }

                Text(selectedOrganization?.name ?? "Organizations & Teams")
                    .font(.title2)
                    .fontWeight(.bold)

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding()

            Divider()

            if let org = selectedOrganization {
                // Show teams for selected organization
                TeamListView(organizationId: org.id ?? UUID())
            } else {
                // Organization list
                OrganizationListViewWithSelection(onSelectOrganization: { org in
                    selectedOrganization = org
                })
            }
        }
        .frame(width: 650, height: 550)
    }
}

// MARK: - Project Card

struct ProjectCardView: View {
    let project: Project
    let onSelect: () -> Void

    @EnvironmentObject var roadmapStore: RoadmapStore
    @State private var isHovering = false

    private var cardCount: Int {
        roadmapStore.cards.filter { $0.projectId == project.id }.count
    }

    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 12) {
                // Color indicator and title
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color(hex: project.colorHex) ?? .accentColor)
                        .frame(width: 6, height: 40)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(project.name)
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .lineLimit(1)

                        if let description = project.description, !description.isEmpty {
                            Text(description)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                    }
                }

                Spacer()

                // Stats
                HStack {
                    Label("\(cardCount) cards", systemImage: "doc.text")
                        .font(.caption)
                        .foregroundStyle(.tertiary)

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(16)
            .frame(height: 160)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(
                        isHovering ? (Color(hex: project.colorHex) ?? .accentColor).opacity(0.5) : Color.clear,
                        lineWidth: 2
                    )
            )
            .shadow(color: .black.opacity(isHovering ? 0.12 : 0.06), radius: isHovering ? 12 : 6, y: isHovering ? 6 : 3)
            .scaleEffect(isHovering ? 1.02 : 1.0)
            .animation(.easeInOut(duration: 0.15), value: isHovering)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovering = hovering
        }
    }
}

#Preview {
    ProjectDashboardView(
        onSelectProject: { _ in },
        onShowSettings: { }
    )
    .environmentObject(RoadmapStore())
}
