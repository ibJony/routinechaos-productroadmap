import Foundation

// MARK: - Team Role

enum TeamRole: String, Codable, CaseIterable {
    case productOwner = "product_owner"
    case productManager = "product_manager"
    case contributor

    var displayName: String {
        switch self {
        case .productOwner: return "Product Owner"
        case .productManager: return "Product Manager"
        case .contributor: return "Contributor"
        }
    }

    var shortName: String {
        switch self {
        case .productOwner: return "PO"
        case .productManager: return "PM"
        case .contributor: return "Contrib"
        }
    }

    var canManageTeam: Bool {
        self == .productOwner
    }

    var canInviteMembers: Bool {
        self != .contributor
    }

    var canManageProjects: Bool {
        self != .contributor
    }

    var canEditCards: Bool {
        true  // All team members can edit cards
    }
}

// MARK: - Team

struct Team: Identifiable, Codable, Equatable {
    var id: UUID?
    var organizationId: UUID
    var name: String
    var description: String?
    var createdBy: UUID?
    var createdAt: Date?
    var updatedAt: Date?

    // Loaded separately
    var members: [TeamMember]?

    enum CodingKeys: String, CodingKey {
        case id
        case organizationId = "organization_id"
        case name
        case description
        case createdBy = "created_by"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    init(
        id: UUID? = nil,
        organizationId: UUID,
        name: String,
        description: String? = nil,
        createdBy: UUID? = nil,
        createdAt: Date? = nil,
        updatedAt: Date? = nil,
        members: [TeamMember]? = nil
    ) {
        self.id = id
        self.organizationId = organizationId
        self.name = name
        self.description = description
        self.createdBy = createdBy
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.members = members
    }

    static func == (lhs: Team, rhs: Team) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Team Member

struct TeamMember: Identifiable, Codable, Equatable {
    var id: UUID
    var teamId: UUID
    var userId: UUID
    var role: TeamRole
    var joinedAt: Date
    var email: String?  // Loaded from auth.users

    enum CodingKeys: String, CodingKey {
        case id
        case teamId = "team_id"
        case userId = "user_id"
        case role
        case joinedAt = "joined_at"
        case email
    }

    init(
        id: UUID = UUID(),
        teamId: UUID,
        userId: UUID,
        role: TeamRole = .contributor,
        joinedAt: Date = Date(),
        email: String? = nil
    ) {
        self.id = id
        self.teamId = teamId
        self.userId = userId
        self.role = role
        self.joinedAt = joinedAt
        self.email = email
    }

    static func == (lhs: TeamMember, rhs: TeamMember) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Invitation

struct Invitation: Identifiable, Codable, Equatable {
    var id: UUID
    var organizationId: UUID
    var teamId: UUID?  // Optional - if set, also adds to team
    var email: String
    var orgRole: OrgRole
    var teamRole: TeamRole?
    var invitedBy: UUID?
    var token: String
    var expiresAt: Date
    var acceptedAt: Date?
    var createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case organizationId = "organization_id"
        case teamId = "team_id"
        case email
        case orgRole = "org_role"
        case teamRole = "team_role"
        case invitedBy = "invited_by"
        case token
        case expiresAt = "expires_at"
        case acceptedAt = "accepted_at"
        case createdAt = "created_at"
    }

    init(
        id: UUID = UUID(),
        organizationId: UUID,
        teamId: UUID? = nil,
        email: String,
        orgRole: OrgRole = .member,
        teamRole: TeamRole? = nil,
        invitedBy: UUID? = nil,
        token: String = Self.generateToken(),
        expiresAt: Date = Calendar.current.date(byAdding: .day, value: 7, to: Date())!,
        acceptedAt: Date? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.organizationId = organizationId
        self.teamId = teamId
        self.email = email
        self.orgRole = orgRole
        self.teamRole = teamRole
        self.invitedBy = invitedBy
        self.token = token
        self.expiresAt = expiresAt
        self.acceptedAt = acceptedAt
        self.createdAt = createdAt
    }

    var isExpired: Bool {
        Date() > expiresAt
    }

    var isPending: Bool {
        acceptedAt == nil && !isExpired
    }

    static func generateToken() -> String {
        let characters = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
        return String((0..<64).map { _ in characters.randomElement()! })
    }

    static func == (lhs: Invitation, rhs: Invitation) -> Bool {
        lhs.id == rhs.id
    }
}
