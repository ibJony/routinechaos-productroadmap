import SwiftUI

struct InviteMemberSheet: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var invitationService = InvitationService.shared
    @StateObject private var teamService = TeamService.shared

    let organizationId: UUID
    var teamId: UUID?

    @State private var email = ""
    @State private var selectedOrgRole: OrgRole = .member
    @State private var selectedTeamRole: TeamRole = .contributor
    @State private var selectedTeamId: UUID?
    @State private var addToTeam = false
    @State private var teams: [Team] = []
    @State private var isSending = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Invite Member")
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

            // Form
            Form {
                Section {
                    TextField("Email address", text: $email)
                        .textFieldStyle(.roundedBorder)
                        .textContentType(.emailAddress)
                } header: {
                    Text("Invite")
                }

                Section {
                    Picker("Organization Role", selection: $selectedOrgRole) {
                        ForEach(OrgRole.allCases.filter { $0 != .owner }, id: \.self) { role in
                            Text(role.displayName).tag(role)
                        }
                    }
                    .pickerStyle(.menu)

                    Text(orgRoleDescription)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("Organization Access")
                }

                // Team assignment (if inviting from org level)
                if teamId == nil {
                    Section {
                        Toggle("Add to a team", isOn: $addToTeam)

                        if addToTeam {
                            if teams.isEmpty {
                                Text("No teams available")
                                    .foregroundStyle(.secondary)
                            } else {
                                Picker("Team", selection: $selectedTeamId) {
                                    Text("Select team...").tag(nil as UUID?)
                                    ForEach(teams) { team in
                                        Text(team.name).tag(team.id as UUID?)
                                    }
                                }
                                .pickerStyle(.menu)

                                if selectedTeamId != nil {
                                    Picker("Team Role", selection: $selectedTeamRole) {
                                        ForEach(TeamRole.allCases, id: \.self) { role in
                                            Text(role.displayName).tag(role)
                                        }
                                    }
                                    .pickerStyle(.menu)
                                }
                            }
                        }
                    } header: {
                        Text("Team Membership")
                    }
                } else {
                    // Inviting directly to a team
                    Section {
                        Picker("Team Role", selection: $selectedTeamRole) {
                            ForEach(TeamRole.allCases, id: \.self) { role in
                                Text(role.displayName).tag(role)
                            }
                        }
                        .pickerStyle(.menu)

                        Text(teamRoleDescription)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } header: {
                        Text("Team Access")
                    }
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)

            Divider()

            // Footer
            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(.bordered)

                Spacer()

                Button("Send Invitation") {
                    sendInvitation()
                }
                .buttonStyle(.borderedProminent)
                .disabled(!isValidEmail || isSending)
            }
            .padding()
        }
        .frame(width: 450, height: teamId == nil ? 520 : 420)
        .task {
            if teamId == nil {
                do {
                    teams = try await teamService.fetchTeams(organizationId: organizationId)
                } catch {
                    // Ignore - teams just won't be available
                }
            }
        }
    }

    private var isValidEmail: Bool {
        let emailRegex = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        return email.range(of: emailRegex, options: .regularExpression) != nil
    }

    private var orgRoleDescription: String {
        switch selectedOrgRole {
        case .owner:
            return "Full control over the organization"
        case .admin:
            return "Can manage teams, invite members, and access all projects"
        case .member:
            return "Can view organization and join teams they're invited to"
        }
    }

    private var teamRoleDescription: String {
        switch selectedTeamRole {
        case .productOwner:
            return "Full control over the team, can manage members and projects"
        case .productManager:
            return "Can manage projects and invite new team members"
        case .contributor:
            return "Can view and edit cards in team projects"
        }
    }

    private func sendInvitation() {
        isSending = true

        let targetTeamId: UUID? = teamId ?? (addToTeam ? selectedTeamId : nil)
        let targetTeamRole: TeamRole? = targetTeamId != nil ? selectedTeamRole : nil

        Task {
            do {
                _ = try await invitationService.inviteToOrganization(
                    organizationId: organizationId,
                    email: email.lowercased().trimmingCharacters(in: .whitespaces),
                    orgRole: selectedOrgRole,
                    teamId: targetTeamId,
                    teamRole: targetTeamRole
                )
                ToastManager.shared.showSuccess("Invitation sent", message: "An invitation has been sent to \(email)")
                dismiss()
            } catch {
                ToastManager.shared.showError("Failed to send invitation", message: error.localizedDescription)
            }
            isSending = false
        }
    }
}

#Preview {
    InviteMemberSheet(organizationId: UUID())
}
