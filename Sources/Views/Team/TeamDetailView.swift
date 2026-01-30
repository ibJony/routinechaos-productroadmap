import SwiftUI

struct TeamDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var teamService = TeamService.shared

    let team: Team

    @State private var editedName: String = ""
    @State private var editedDescription: String = ""
    @State private var members: [TeamMember] = []
    @State private var isLoading = true
    @State private var selectedTab = 0
    @State private var showInviteSheet = false
    @State private var showDeleteConfirmation = false
    @State private var currentUserRole: TeamRole?

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text(team.name)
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
            }
        }
        .frame(width: 550, height: 450)
        .task {
            await loadData()
        }
        .sheet(isPresented: $showInviteSheet) {
            InviteMemberSheet(organizationId: team.organizationId, teamId: team.id)
        }
        .alert("Delete Team?", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                deleteTeam()
            }
        } message: {
            Text("This will permanently delete \"\(team.name)\" and remove all members. Projects assigned to this team will be unassigned.")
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
            } header: {
                Text("Team Details")
            }

            if currentUserRole?.canManageTeam == true {
                Section {
                    Button("Save Changes") {
                        saveChanges()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(editedName.trimmingCharacters(in: .whitespaces).isEmpty)
                }

                Section {
                    Button("Delete Team", role: .destructive) {
                        showDeleteConfirmation = true
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private var membersTab: some View {
        VStack(spacing: 0) {
            if currentUserRole?.canInviteMembers == true {
                HStack {
                    Spacer()
                    Button {
                        showInviteSheet = true
                    } label: {
                        Label("Add Member", systemImage: "person.badge.plus")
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

                                HStack(spacing: 4) {
                                    Text(member.role.displayName)
                                        .font(.caption)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(roleColor(for: member.role).opacity(0.2))
                                        .foregroundStyle(roleColor(for: member.role))
                                        .clipShape(Capsule())
                                }
                            }

                            Spacer()

                            if currentUserRole?.canManageTeam == true {
                                Menu {
                                    ForEach(TeamRole.allCases, id: \.self) { role in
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

    private func roleColor(for role: TeamRole) -> Color {
        switch role {
        case .productOwner: return .orange
        case .productManager: return .blue
        case .contributor: return .gray
        }
    }

    private func loadData() async {
        guard let teamId = team.id else {
            isLoading = false
            return
        }

        isLoading = true

        // Load current user's role
        currentUserRole = try? await teamService.getUserRole(in: teamId)

        editedName = team.name
        editedDescription = team.description ?? ""

        // Load members
        do {
            members = try await teamService.fetchMembers(teamId: teamId)
        } catch {
            ToastManager.shared.showError("Failed to load members")
        }

        isLoading = false
    }

    private func saveChanges() {
        var updated = team
        updated.name = editedName.trimmingCharacters(in: .whitespaces)
        updated.description = editedDescription.isEmpty ? nil : editedDescription

        Task {
            do {
                try await teamService.updateTeam(updated)
                ToastManager.shared.showSuccess("Team updated")
            } catch {
                ToastManager.shared.showError("Failed to update team")
            }
        }
    }

    private func updateMemberRole(_ member: TeamMember, to role: TeamRole) {
        Task {
            do {
                try await teamService.updateMemberRole(memberId: member.id, role: role)
                await loadData()
            } catch {
                ToastManager.shared.showError("Failed to update role")
            }
        }
    }

    private func removeMember(_ member: TeamMember) {
        Task {
            do {
                try await teamService.removeMember(memberId: member.id)
                members.removeAll { $0.id == member.id }
                ToastManager.shared.showSuccess("Member removed")
            } catch {
                ToastManager.shared.showError("Failed to remove member")
            }
        }
    }

    private func deleteTeam() {
        Task {
            do {
                try await teamService.deleteTeam(team)
                ToastManager.shared.showSuccess("Team deleted")
                dismiss()
            } catch {
                ToastManager.shared.showError("Failed to delete team")
            }
        }
    }
}

#Preview {
    TeamDetailView(
        team: Team(
            organizationId: UUID(),
            name: "Engineering",
            description: "Product engineering team",
            createdBy: UUID()
        )
    )
}
