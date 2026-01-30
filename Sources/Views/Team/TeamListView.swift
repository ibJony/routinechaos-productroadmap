import SwiftUI

struct TeamListView: View {
    @StateObject private var teamService = TeamService.shared
    let organizationId: UUID

    @State private var showCreateSheet = false
    @State private var selectedTeam: Team?

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Teams")
                    .font(.title2)
                    .fontWeight(.semibold)

                Spacer()

                Button {
                    showCreateSheet = true
                } label: {
                    Label("New Team", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()

            Divider()

            if teamService.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if teamService.teams.isEmpty {
                emptyStateView
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(teamService.teams) { team in
                            TeamCardView(team: team) {
                                selectedTeam = team
                            }
                        }
                    }
                    .padding()
                }
            }
        }
        .sheet(isPresented: $showCreateSheet) {
            CreateTeamSheet(organizationId: organizationId)
        }
        .sheet(item: $selectedTeam) { team in
            TeamDetailView(team: team)
        }
        .task {
            do {
                _ = try await teamService.fetchTeams(organizationId: organizationId)
            } catch {
                ToastManager.shared.showError("Failed to load teams", message: error.localizedDescription)
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.3")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)

            Text("No Teams")
                .font(.title3)
                .fontWeight(.medium)

            Text("Create a team to organize your projects")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                showCreateSheet = true
            } label: {
                Label("Create Team", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

struct TeamCardView: View {
    let team: Team
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 16) {
                // Icon
                Circle()
                    .fill(Color.blue.opacity(0.2))
                    .frame(width: 48, height: 48)
                    .overlay {
                        Image(systemName: "person.3.fill")
                            .foregroundStyle(.blue)
                    }

                VStack(alignment: .leading, spacing: 4) {
                    Text(team.name)
                        .font(.headline)
                        .foregroundStyle(.primary)

                    if let description = team.description, !description.isEmpty {
                        Text(description)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundStyle(.tertiary)
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    TeamListView(organizationId: UUID())
        .frame(width: 500, height: 400)
}
