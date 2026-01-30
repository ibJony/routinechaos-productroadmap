import Foundation
import Supabase

@MainActor
class PlatformAdminService: ObservableObject {
    static let shared = PlatformAdminService()

    @Published var allOrganizations: [Organization] = []
    @Published var isLoading = false

    // Platform admin emails - can be configured
    private var platformAdminEmails: Set<String> {
        let stored = UserDefaults.standard.stringArray(forKey: "platformAdminEmails") ?? []
        // Default admin email if none configured
        return Set(stored.isEmpty ? ["admin@rmlab.io"] : stored)
    }

    private var client: SupabaseClient? {
        AuthService.shared.client
    }

    private init() {}

    // MARK: - Platform Admin Check

    var isPlatformAdmin: Bool {
        guard let email = AuthService.shared.currentUser?.email else {
            // In offline mode, check local setting
            return UserDefaults.standard.bool(forKey: "isLocalPlatformAdmin")
        }
        return platformAdminEmails.contains(email.lowercased())
    }

    func setLocalPlatformAdmin(_ isAdmin: Bool) {
        UserDefaults.standard.set(isAdmin, forKey: "isLocalPlatformAdmin")
        objectWillChange.send()
    }

    func addPlatformAdminEmail(_ email: String) {
        var emails = UserDefaults.standard.stringArray(forKey: "platformAdminEmails") ?? []
        emails.append(email.lowercased())
        UserDefaults.standard.set(emails, forKey: "platformAdminEmails")
    }

    func removePlatformAdminEmail(_ email: String) {
        var emails = UserDefaults.standard.stringArray(forKey: "platformAdminEmails") ?? []
        emails.removeAll { $0.lowercased() == email.lowercased() }
        UserDefaults.standard.set(emails, forKey: "platformAdminEmails")
    }

    func getPlatformAdminEmails() -> [String] {
        UserDefaults.standard.stringArray(forKey: "platformAdminEmails") ?? ["admin@rmlab.io"]
    }

    // MARK: - Fetch All Organizations (Platform Admin only)

    func fetchAllOrganizations() async throws -> [Organization] {
        guard isPlatformAdmin else {
            throw AppError.authError("Not authorized as Platform Admin")
        }

        isLoading = true
        defer { isLoading = false }

        // In offline mode, get all local organizations
        if !AuthService.shared.isAuthenticated {
            let orgs = try DatabaseService.shared.getLocalOrganizations()
            allOrganizations = orgs
            return orgs
        }

        // In cloud mode, fetch all organizations (requires admin privileges in Supabase)
        guard let client = client else {
            throw AppError.networkError("Supabase client not configured")
        }

        let orgsResponse: [Organization] = try await client
            .from("organizations")
            .select()
            .order("created_at", ascending: true)
            .execute()
            .value

        allOrganizations = orgsResponse
        return orgsResponse
    }

    // MARK: - Platform Admin Actions

    func deleteOrganization(_ org: Organization) async throws {
        guard isPlatformAdmin else {
            throw AppError.authError("Not authorized as Platform Admin")
        }

        // In offline mode
        if !AuthService.shared.isAuthenticated {
            if let orgId = org.id {
                try DatabaseService.shared.deleteLocalOrganization(orgId)
            }
            allOrganizations.removeAll { $0.id == org.id }
            return
        }

        // In cloud mode
        guard let client = client, let orgId = org.id else {
            throw AppError.networkError("Invalid organization")
        }

        try await client
            .from("organizations")
            .delete()
            .eq("id", value: orgId.uuidString)
            .execute()

        allOrganizations.removeAll { $0.id == org.id }
    }
}
