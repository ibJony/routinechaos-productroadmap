import Foundation
import Supabase

@MainActor
class InvitationService: ObservableObject {
    static let shared = InvitationService()

    @Published var pendingInvitations: [Invitation] = []
    @Published var isLoading = false

    private var client: SupabaseClient? {
        AuthService.shared.client
    }

    private init() {}

    // MARK: - Invitations

    func inviteToOrganization(
        organizationId: UUID,
        email: String,
        orgRole: OrgRole = .member,
        teamId: UUID? = nil,
        teamRole: TeamRole? = nil
    ) async throws -> Invitation {
        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        guard let userId = AuthService.shared.currentUser?.id else {
            throw AppError.networkError("User not authenticated")
        }

        isLoading = true
        defer { isLoading = false }

        let invitation = Invitation(
            organizationId: organizationId,
            teamId: teamId,
            email: email.lowercased().trimmingCharacters(in: .whitespaces),
            orgRole: orgRole,
            teamRole: teamRole,
            invitedBy: userId
        )

        let insertedInvitation: Invitation = try await client
            .from("invitations")
            .insert(invitation)
            .select()
            .single()
            .execute()
            .value

        pendingInvitations.append(insertedInvitation)
        return insertedInvitation
    }

    func getPendingInvitations(organizationId: UUID) async throws -> [Invitation] {
        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        isLoading = true
        defer { isLoading = false }

        let invitations: [Invitation] = try await client
            .from("invitations")
            .select()
            .eq("organization_id", value: organizationId.uuidString)
            .is("accepted_at", value: nil)
            .gt("expires_at", value: ISO8601DateFormatter().string(from: Date()))
            .order("created_at", ascending: false)
            .execute()
            .value

        pendingInvitations = invitations
        return invitations
    }

    func cancelInvitation(_ invitationId: UUID) async throws {
        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        isLoading = true
        defer { isLoading = false }

        try await client
            .from("invitations")
            .delete()
            .eq("id", value: invitationId.uuidString)
            .execute()

        pendingInvitations.removeAll { $0.id == invitationId }
    }

    func acceptInvitation(token: String) async throws {
        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        guard let userId = AuthService.shared.currentUser?.id else {
            throw AppError.networkError("User not authenticated")
        }

        isLoading = true
        defer { isLoading = false }

        // Find the invitation
        let invitations: [Invitation] = try await client
            .from("invitations")
            .select()
            .eq("token", value: token)
            .is("accepted_at", value: nil)
            .execute()
            .value

        guard let invitation = invitations.first else {
            throw AppError.validationError("Invalid or expired invitation")
        }

        if invitation.isExpired {
            throw AppError.validationError("This invitation has expired")
        }

        // Add user to organization
        let orgMembership = OrganizationMember(
            organizationId: invitation.organizationId,
            userId: userId,
            role: invitation.orgRole
        )

        try await client
            .from("organization_members")
            .insert(orgMembership)
            .execute()

        // Add to team if specified
        if let teamId = invitation.teamId, let teamRole = invitation.teamRole {
            let teamMembership = TeamMember(
                teamId: teamId,
                userId: userId,
                role: teamRole
            )

            try await client
                .from("team_members")
                .insert(teamMembership)
                .execute()
        }

        // Mark invitation as accepted
        try await client
            .from("invitations")
            .update(["accepted_at": ISO8601DateFormatter().string(from: Date())])
            .eq("id", value: invitation.id.uuidString)
            .execute()
    }

    // MARK: - User Invitations

    func getMyPendingInvitations() async throws -> [Invitation] {
        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        guard let userEmail = AuthService.shared.currentUser?.email else {
            return []
        }

        let invitations: [Invitation] = try await client
            .from("invitations")
            .select()
            .eq("email", value: userEmail.lowercased())
            .is("accepted_at", value: nil)
            .gt("expires_at", value: ISO8601DateFormatter().string(from: Date()))
            .execute()
            .value

        return invitations
    }

    func declineInvitation(_ invitationId: UUID) async throws {
        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        // Simply delete the invitation to decline
        try await client
            .from("invitations")
            .delete()
            .eq("id", value: invitationId.uuidString)
            .execute()
    }
}
