import SwiftUI

struct TeamsContainerView: View {
    @StateObject private var organizationService = OrganizationService.shared
    @ObservedObject private var authService = AuthService.shared
    @State private var selectedOrganization: Organization?

    var body: some View {
        VStack(spacing: 0) {
            if let org = selectedOrganization {
                // Show teams for selected organization
                VStack(spacing: 0) {
                    // Back button header
                    HStack {
                        Button {
                            selectedOrganization = nil
                        } label: {
                            Label("Organizations", systemImage: "chevron.left")
                        }
                        .buttonStyle(.bordered)

                        Spacer()

                        Text(org.name)
                            .font(.headline)
                            .foregroundColor(Color(NSColor.labelColor))

                        Spacer()
                    }
                    .padding()
                    .background(.bar)

                    TeamListView(organizationId: org.id ?? UUID())
                }
            } else {
                // Show organizations list
                OrganizationListViewWithSelection(onSelectOrganization: { org in
                    selectedOrganization = org
                })
            }

            // Cloud sync status (only show when not authenticated)
            if !authService.isAuthenticated {
                HStack(spacing: 8) {
                    Image(systemName: "info.circle")
                        .foregroundColor(.blue)
                    Text("Teams & Organizations are stored locally. Sign in to sync across devices.")
                        .font(.caption)
                        .foregroundColor(Color(NSColor.secondaryLabelColor))
                    Spacer()
                    Button("Configure Sync") {
                        NotificationCenter.default.post(name: .showAPIKeySettings, object: nil)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
                .padding()
                .background(Color(NSColor.controlBackgroundColor))
            }
        }
    }
}

// MARK: - Organization List with Selection Support

struct OrganizationListViewWithSelection: View {
    @StateObject private var organizationService = OrganizationService.shared
    @State private var showCreateSheet = false
    var onSelectOrganization: (Organization) -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Organizations")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundColor(Color(NSColor.labelColor))

                    Text("Manage your organizations and teams")
                        .font(.caption)
                        .foregroundColor(Color(NSColor.secondaryLabelColor))
                }

                Spacer()

                Button {
                    showCreateSheet = true
                } label: {
                    Label("New Organization", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .background(.bar)

            Divider()

            if organizationService.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if organizationService.organizations.isEmpty {
                emptyStateView
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(organizationService.organizations) { org in
                            OrganizationCardView(organization: org) {
                                onSelectOrganization(org)
                            }
                        }
                    }
                    .padding()
                }
            }
        }
        .sheet(isPresented: $showCreateSheet) {
            CreateOrganizationSheet()
        }
        .task {
            do {
                _ = try await organizationService.fetchOrganizations()
            } catch {
                print("Error loading organizations: \(error)")
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "building.2")
                .font(.system(size: 48))
                .foregroundColor(Color(NSColor.tertiaryLabelColor))

            VStack(spacing: 8) {
                Text("No Organizations Yet")
                    .font(.headline)
                    .foregroundColor(Color(NSColor.labelColor))

                Text("Create an organization to manage teams and collaborate on projects.")
                    .font(.subheadline)
                    .foregroundColor(Color(NSColor.secondaryLabelColor))
                    .multilineTextAlignment(.center)
            }

            Button {
                showCreateSheet = true
            } label: {
                Label("Create Organization", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(40)
    }
}

// MARK: - Organization Card View

struct OrganizationCardView: View {
    let organization: Organization
    var onTap: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                // Icon
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.accentColor.opacity(0.15))
                        .frame(width: 44, height: 44)

                    Image(systemName: "building.2")
                        .font(.system(size: 18))
                        .foregroundColor(.accentColor)
                }

                // Info
                VStack(alignment: .leading, spacing: 4) {
                    Text(organization.name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Color(NSColor.labelColor))

                    if let description = organization.description {
                        Text(description)
                            .font(.system(size: 13))
                            .foregroundColor(Color(NSColor.secondaryLabelColor))
                            .lineLimit(1)
                    }
                }

                Spacer()

                // Arrow
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Color(NSColor.tertiaryLabelColor))
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(NSColor.controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(
                        isHovering ? Color.accentColor.opacity(0.5) : Color(NSColor.separatorColor).opacity(0.5),
                        lineWidth: 1
                    )
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovering = hovering
        }
    }
}

#Preview {
    TeamsContainerView()
}
