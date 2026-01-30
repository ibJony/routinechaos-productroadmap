import Foundation

// MARK: - Organization Role

enum OrgRole: String, Codable, CaseIterable {
    case owner
    case admin
    case member

    var displayName: String {
        switch self {
        case .owner: return "Owner"
        case .admin: return "Admin"
        case .member: return "Member"
        }
    }

    var canManageOrg: Bool {
        self == .owner || self == .admin
    }

    var canCreateTeams: Bool {
        self == .owner || self == .admin
    }

    var canInviteToOrg: Bool {
        self == .owner || self == .admin
    }

    var canDeleteOrg: Bool {
        self == .owner
    }

    var canRemoveMembers: Bool {
        self == .owner || self == .admin
    }
}

// MARK: - Organization

struct Organization: Identifiable, Codable, Equatable {
    var id: UUID?
    var name: String
    var slug: String?
    var description: String?
    var logoURL: String?
    var createdBy: UUID?
    var createdAt: Date?
    var updatedAt: Date?

    // Loaded separately
    var teams: [Team]?
    var members: [OrganizationMember]?

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case slug
        case description
        case logoURL = "logo_url"
        case createdBy = "created_by"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    init(
        id: UUID? = nil,
        name: String,
        slug: String? = nil,
        description: String? = nil,
        logoURL: String? = nil,
        createdBy: UUID? = nil,
        createdAt: Date? = nil,
        updatedAt: Date? = nil,
        teams: [Team]? = nil,
        members: [OrganizationMember]? = nil
    ) {
        self.id = id
        self.name = name
        self.slug = slug ?? Self.generateSlug(from: name)
        self.description = description
        self.logoURL = logoURL
        self.createdBy = createdBy
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.teams = teams
        self.members = members
    }

    static func == (lhs: Organization, rhs: Organization) -> Bool {
        lhs.id == rhs.id
    }

    static func generateSlug(from name: String) -> String {
        let lowercased = name.lowercased()
        let alphanumeric = lowercased.filter { $0.isLetter || $0.isNumber || $0 == " " }
        let slug = alphanumeric.replacingOccurrences(of: " ", with: "-")
        return slug.isEmpty ? UUID().uuidString.lowercased().prefix(8).description : slug
    }
}

// MARK: - Organization Member

struct OrganizationMember: Identifiable, Codable, Equatable {
    var id: UUID
    var organizationId: UUID
    var userId: UUID
    var role: OrgRole
    var joinedAt: Date
    var email: String?  // Loaded from auth.users

    enum CodingKeys: String, CodingKey {
        case id
        case organizationId = "organization_id"
        case userId = "user_id"
        case role
        case joinedAt = "joined_at"
        case email
    }

    init(
        id: UUID = UUID(),
        organizationId: UUID,
        userId: UUID,
        role: OrgRole = .member,
        joinedAt: Date = Date(),
        email: String? = nil
    ) {
        self.id = id
        self.organizationId = organizationId
        self.userId = userId
        self.role = role
        self.joinedAt = joinedAt
        self.email = email
    }

    static func == (lhs: OrganizationMember, rhs: OrganizationMember) -> Bool {
        lhs.id == rhs.id
    }
}
