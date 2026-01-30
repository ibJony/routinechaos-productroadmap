import Foundation
import Supabase

@MainActor
class TeamService: ObservableObject {
    static let shared = TeamService()

    @Published var teams: [Team] = []
    @Published var currentTeam: Team?
    @Published var isLoading = false

    private var client: SupabaseClient? {
        AuthService.shared.client
    }

    private var isOfflineMode: Bool {
        !AuthService.shared.isAuthenticated
    }

    private init() {}

    // MARK: - Team CRUD

    func fetchTeams(organizationId: UUID) async throws -> [Team] {
        isLoading = true
        defer { isLoading = false }

        // Use local storage in offline mode
        if isOfflineMode {
            let localTeams = try DatabaseService.shared.getLocalTeams(forOrganization: organizationId)
            teams = localTeams
            return localTeams
        }

        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        let teamsResponse: [Team] = try await client
            .from("teams")
            .select()
            .eq("organization_id", value: organizationId.uuidString)
            .order("created_at", ascending: true)
            .execute()
            .value

        teams = teamsResponse
        return teamsResponse
    }

    func createTeam(organizationId: UUID, name: String, description: String? = nil) async throws -> Team {
        isLoading = true
        defer { isLoading = false }

        // Use local storage in offline mode
        if isOfflineMode {
            let team = Team(
                organizationId: organizationId,
                name: name,
                description: description,
                createdBy: nil
            )
            let created = try DatabaseService.shared.createLocalTeam(team)
            teams.append(created)
            return created
        }

        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        guard let userId = AuthService.shared.currentUser?.id else {
            throw AppError.networkError("User not authenticated")
        }

        let team = Team(
            organizationId: organizationId,
            name: name,
            description: description,
            createdBy: userId
        )

        // Insert team
        let insertedTeam: Team = try await client
            .from("teams")
            .insert(team)
            .select()
            .single()
            .execute()
            .value

        // Add creator as Product Owner
        guard let insertedTeamId = insertedTeam.id else {
            throw AppError.databaseError("Failed to get team ID")
        }
        let membership = TeamMember(
            teamId: insertedTeamId,
            userId: userId,
            role: .productOwner
        )

        try await client
            .from("team_members")
            .insert(membership)
            .execute()

        teams.append(insertedTeam)
        return insertedTeam
    }

    func updateTeam(_ team: Team) async throws {
        isLoading = true
        defer { isLoading = false }

        guard let teamId = team.id else {
            throw AppError.databaseError("Team ID is required")
        }

        // Use local storage in offline mode
        if isOfflineMode {
            try DatabaseService.shared.updateLocalTeam(team)
            if let index = teams.firstIndex(where: { $0.id == team.id }) {
                var updated = team
                updated.updatedAt = Date()
                teams[index] = updated
            }
            if currentTeam?.id == team.id {
                var updated = team
                updated.updatedAt = Date()
                currentTeam = updated
            }
            return
        }

        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        var updated = team
        updated.updatedAt = Date()

        try await client
            .from("teams")
            .update(updated)
            .eq("id", value: teamId.uuidString)
            .execute()

        if let index = teams.firstIndex(where: { $0.id == team.id }) {
            teams[index] = updated
        }

        if currentTeam?.id == team.id {
            currentTeam = updated
        }
    }

    func deleteTeam(_ team: Team) async throws {
        isLoading = true
        defer { isLoading = false }

        guard let teamId = team.id else {
            throw AppError.databaseError("Team ID is required")
        }

        // Use local storage in offline mode
        if isOfflineMode {
            try DatabaseService.shared.deleteLocalTeam(teamId)
            teams.removeAll { $0.id == team.id }
            if currentTeam?.id == team.id {
                currentTeam = nil
            }
            return
        }

        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        try await client
            .from("teams")
            .delete()
            .eq("id", value: teamId.uuidString)
            .execute()

        teams.removeAll { $0.id == team.id }

        if currentTeam?.id == team.id {
            currentTeam = nil
        }
    }

    // MARK: - Team Members

    func fetchMembers(teamId: UUID) async throws -> [TeamMember] {
        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        let members: [TeamMember] = try await client
            .from("team_members")
            .select("*, users:user_id(email)")
            .eq("team_id", value: teamId.uuidString)
            .execute()
            .value

        return members
    }

    func addMember(teamId: UUID, userId: UUID, role: TeamRole = .contributor) async throws {
        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        let membership = TeamMember(
            teamId: teamId,
            userId: userId,
            role: role
        )

        try await client
            .from("team_members")
            .insert(membership)
            .execute()
    }

    func updateMemberRole(memberId: UUID, role: TeamRole) async throws {
        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        try await client
            .from("team_members")
            .update(["role": role.rawValue])
            .eq("id", value: memberId.uuidString)
            .execute()
    }

    func removeMember(memberId: UUID) async throws {
        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        try await client
            .from("team_members")
            .delete()
            .eq("id", value: memberId.uuidString)
            .execute()
    }

    // MARK: - Helpers

    func getUserRole(in teamId: UUID) async throws -> TeamRole? {
        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        guard let userId = AuthService.shared.currentUser?.id else {
            return nil
        }

        let members: [TeamMember] = try await client
            .from("team_members")
            .select()
            .eq("team_id", value: teamId.uuidString)
            .eq("user_id", value: userId.uuidString)
            .execute()
            .value

        return members.first?.role
    }
}
