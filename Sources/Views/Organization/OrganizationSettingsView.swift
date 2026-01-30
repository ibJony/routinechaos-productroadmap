import SwiftUI

struct OrganizationSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var organizationService = OrganizationService.shared
    @StateObject private var teamService = TeamService.shared

    let organization: Organization

    @State private var editedName: String = ""
    @State private var editedDescription: String = ""
    @State private var members: [OrganizationMember] = []
    @State private var teams: [Team] = []
    @State private var isLoading = true
    @State private var selectedTab = 0
    @State private var showInviteSheet = false
    @State private var showCreateTeamSheet = false
    @State private var showDeleteConfirmation = false
    @State private var currentUserRole: OrgRole?

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text(organization.name)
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

            TabView(selection: $selectedTab) {
                // General Settings
                generalSettingsTab
                    .tabItem {
                        Label("General", systemImage: "gear")
                    }
                    .tag(0)

                // Members
                membersTab
                    .tabItem {
                        Label("Members", systemImage: "person.2")
                    }
                    .tag(1)

                // Teams
                teamsTab
                    .tabItem {
                        Label("Teams", systemImage: "person.3")
                    }
                    .tag(2)
            }
        }
        .frame(width: 600, height: 500)
        .task {
            await loadData()
        }
        .sheet(isPresented: $showInviteSheet) {
            if let orgId = organization.id {
                InviteMemberSheet(organizationId: orgId)
            }
        }
        .sheet(isPresented: $showCreateTeamSheet) {
            if let orgId = organization.id {
                CreateTeamSheet(organizationId: orgId)
            }
        }
        .alert("Delete Organization?", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                deleteOrganization()
            }
        } message: {
            Text("This will permanently delete \"\(organization.name)\" and all its teams, projects, and cards. This action cannot be undone.")
        }
    }

    private var generalSettingsTab: some View {
        Form {
            Section {
                TextField("Name", text: $editedName)
                    .textFieldStyle(.roundedBorder)

                TextField("Description", text: $editedDescription, axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                    .lineLimit(3...5)

                HStack {
                    Text("Slug:")
                        .foregroundStyle(.secondary)
                    Text("@\(organization.slug ?? "")")
                        .font(.system(.body, design: .monospaced))
                }
            } header: {
                Text("Organization Details")
            }

            if currentUserRole?.canManageOrg == true {
                Section {
                    Button("Save Changes") {
                        saveChanges()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(editedName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }

            if currentUserRole?.canDeleteOrg == true {
                Section {
                    Button("Delete Organization", role: .destructive) {
                        showDeleteConfirmation = true
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private var membersTab: some View {
        VStack(spacing: 0) {
            if currentUserRole?.canInviteToOrg == true {
                HStack {
                    Spacer()
                    Button {
                        showInviteSheet = true
                    } label: {
                        Label("Invite Member", systemImage: "person.badge.plus")
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()

                Divider()
            }

            if isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if members.isEmpty {
                Text("No members")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(members) { member in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(member.email ?? "Unknown")
                                    .font(.headline)
                                Text(member.role.displayName)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            if currentUserRole?.canManageOrg == true && member.role != .owner {
                                Menu {
                                    ForEach(OrgRole.allCases.filter { $0 != .owner }, id: \.self) { role in
                                        Button {
                                            updateMemberRole(member, to: role)
                                        } label: {
                                            HStack {
                                                Text(role.displayName)
                                                if member.role == role {
                                                    Image(systemName: "checkmark")
                                                }
                                            }
                                        }
                                    }

                                    Divider()

                                    Button("Remove", role: .destructive) {
                                        removeMember(member)
                                    }
                                } label: {
                                    Image(systemName: "ellipsis.circle")
                                }
                                .menuStyle(.borderlessButton)
                            }
                        }
                    }
                }
            }
        }
    }

    private var teamsTab: some View {
        VStack(spacing: 0) {
            if currentUserRole?.canCreateTeams == true {
                HStack {
                    Spacer()
                    Button {
                        showCreateTeamSheet = true
                    } label: {
                        Label("Create Team", systemImage: "person.3.fill")
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()

                Divider()
            }

            if isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if teams.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "person.3")
                        .font(.system(size: 36))
                        .foregroundStyle(.secondary)
                    Text("No teams yet")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(teams) { team in
                        TeamRowView(team: team)
                    }
                }
            }
        }
    }

    private func loadData() async {
        guard let orgId = organization.id else {
            isLoading = false
            return
        }

        isLoading = true

        // Load current user's role
        currentUserRole = try? await organizationService.getUserRole(in: orgId)

        editedName = organization.name
        editedDescription = organization.description ?? ""

        // Load members
        do {
            members = try await organizationService.fetchMembers(organizationId: orgId)
        } catch {
            ToastManager.shared.showError("Failed to load members")
        }

        // Load teams
        do {
            teams = try await teamService.fetchTeams(organizationId: orgId)
        } catch {
            ToastManager.shared.showError("Failed to load teams")
        }

        isLoading = false
    }

    private func saveChanges() {
        var updated = organization
        updated.name = editedName.trimmingCharacters(in: .whitespaces)
        updated.description = editedDescription.isEmpty ? nil : editedDescription

        Task {
            do {
                try await organizationService.updateOrganization(updated)
                ToastManager.shared.showSuccess("Organization updated")
            } catch {
                ToastManager.shared.showError("Failed to update organization")
            }
        }
    }

    private func updateMemberRole(_ member: OrganizationMember, to role: OrgRole) {
        Task {
            do {
                try await organizationService.updateMemberRole(memberId: member.id, role: role)
                await loadData()
            } catch {
                ToastManager.shared.showError("Failed to update role")
            }
        }
    }

    private func removeMember(_ member: OrganizationMember) {
        Task {
            do {
                try await organizationService.removeMember(memberId: member.id)
                members.removeAll { $0.id == member.id }
                ToastManager.shared.showSuccess("Member removed")
            } catch {
                ToastManager.shared.showError("Failed to remove member")
            }
        }
    }

    private func deleteOrganization() {
        Task {
            do {
                try await organizationService.deleteOrganization(organization)
                ToastManager.shared.showSuccess("Organization deleted")
                dismiss()
            } catch {
                ToastManager.shared.showError("Failed to delete organization")
            }
        }
    }
}

struct TeamRowView: View {
    let team: Team

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(team.name)
                    .font(.headline)

                if let description = team.description, !description.isEmpty {
                    Text(description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .foregroundStyle(.tertiary)
        }
        .contentShape(Rectangle())
    }
}

#Preview {
    OrganizationSettingsView(
        organization: Organization(
            name: "Test Org",
            slug: "test-org",
            createdBy: UUID()
        )
    )
}
