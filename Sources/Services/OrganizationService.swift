import Foundation
import Supabase

@MainActor
class OrganizationService: ObservableObject {
    static let shared = OrganizationService()

    @Published var organizations: [Organization] = []
    @Published var currentOrganization: Organization?
    @Published var isLoading = false
    @Published var error: String?

    private var client: SupabaseClient? {
        AuthService.shared.client
    }

    private var isOfflineMode: Bool {
        !AuthService.shared.isAuthenticated
    }

    private init() {}

    // MARK: - Organization CRUD

    func fetchOrganizations() async throws -> [Organization] {
        isLoading = true
        defer { isLoading = false }

        // Use local storage in offline mode
        if isOfflineMode {
            let localOrgs = try DatabaseService.shared.getLocalOrganizations()
            organizations = localOrgs
            return localOrgs
        }

        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        guard let userId = AuthService.shared.currentUser?.id else {
            throw AppError.networkError("User not authenticated")
        }

        // Get organizations where user is a member
        let membershipResponse: [OrganizationMember] = try await client
            .from("organization_members")
            .select()
            .eq("user_id", value: userId.uuidString)
            .execute()
            .value

        let orgIds = membershipResponse.map { $0.organizationId.uuidString }

        guard !orgIds.isEmpty else {
            organizations = []
            return []
        }

        let orgsResponse: [Organization] = try await client
            .from("organizations")
            .select()
            .in("id", values: orgIds)
            .order("created_at", ascending: true)
            .execute()
            .value

        organizations = orgsResponse
        return orgsResponse
    }

    func createOrganization(name: String, slug: String? = nil, description: String? = nil) async throws -> Organization {
        isLoading = true
        defer { isLoading = false }

        // Use local storage in offline mode
        if isOfflineMode {
            let org = Organization(
                name: name,
                slug: slug ?? Organization.generateSlug(from: name),
                description: description,
                createdBy: nil
            )
            let created = try DatabaseService.shared.createLocalOrganization(org)
            organizations.append(created)
            return created
        }

        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        guard let userId = AuthService.shared.currentUser?.id else {
            throw AppError.networkError("User not authenticated")
        }

        let org = Organization(
            name: name,
            slug: slug,
            description: description,
            createdBy: userId
        )

        // Insert organization
        let insertedOrg: Organization = try await client
            .from("organizations")
            .insert(org)
            .select()
            .single()
            .execute()
            .value

        // Add creator as owner
        guard let insertedOrgId = insertedOrg.id else {
            throw AppError.databaseError("Failed to get organization ID")
        }
        let membership = OrganizationMember(
            organizationId: insertedOrgId,
            userId: userId,
            role: .owner
        )

        try await client
            .from("organization_members")
            .insert(membership)
            .execute()

        organizations.append(insertedOrg)
        return insertedOrg
    }

    func updateOrganization(_ org: Organization) async throws {
        isLoading = true
        defer { isLoading = false }

        guard let orgId = org.id else {
            throw AppError.databaseError("Organization ID is required")
        }

        // Use local storage in offline mode
        if isOfflineMode {
            try DatabaseService.shared.updateLocalOrganization(org)
            if let index = organizations.firstIndex(where: { $0.id == org.id }) {
                var updated = org
                updated.updatedAt = Date()
                organizations[index] = updated
            }
            if currentOrganization?.id == org.id {
                var updated = org
                updated.updatedAt = Date()
                currentOrganization = updated
            }
            return
        }

        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        var updated = org
        updated.updatedAt = Date()

        try await client
            .from("organizations")
            .update(updated)
            .eq("id", value: orgId.uuidString)
            .execute()

        if let index = organizations.firstIndex(where: { $0.id == org.id }) {
            organizations[index] = updated
        }

        if currentOrganization?.id == org.id {
            currentOrganization = updated
        }
    }

    func deleteOrganization(_ org: Organization) async throws {
        isLoading = true
        defer { isLoading = false }

        // Use local storage in offline mode
        if isOfflineMode {
            if let orgId = org.id {
                try DatabaseService.shared.deleteLocalOrganization(orgId)
            }
            organizations.removeAll { $0.id == org.id }
            if currentOrganization?.id == org.id {
                currentOrganization = organizations.first
            }
            return
        }

        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        guard let orgId = org.id else {
            throw AppError.databaseError("Organization ID is required")
        }

        // Cascade delete handled by database
        try await client
            .from("organizations")
            .delete()
            .eq("id", value: orgId.uuidString)
            .execute()

        organizations.removeAll { $0.id == org.id }

        if currentOrganization?.id == org.id {
            currentOrganization = organizations.first
        }
    }

    // MARK: - Members

    func fetchMembers(organizationId: UUID) async throws -> [OrganizationMember] {
        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        let members: [OrganizationMember] = try await client
            .from("organization_members")
            .select("*, users:user_id(email)")
            .eq("organization_id", value: organizationId.uuidString)
            .execute()
            .value

        return members
    }

    func updateMemberRole(memberId: UUID, role: OrgRole) async throws {
        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        try await client
            .from("organization_members")
            .update(["role": role.rawValue])
            .eq("id", value: memberId.uuidString)
            .execute()
    }

    func removeMember(memberId: UUID) async throws {
        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        try await client
            .from("organization_members")
            .delete()
            .eq("id", value: memberId.uuidString)
            .execute()
    }

    // MARK: - Helpers

    func getUserRole(in organizationId: UUID) async throws -> OrgRole? {
        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        guard let userId = AuthService.shared.currentUser?.id else {
            return nil
        }

        let members: [OrganizationMember] = try await client
            .from("organization_members")
            .select()
            .eq("organization_id", value: organizationId.uuidString)
            .eq("user_id", value: userId.uuidString)
            .execute()
            .value

        return members.first?.role
    }
}
