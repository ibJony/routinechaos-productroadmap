import Foundation
import SwiftUI

struct Project: Identifiable, Codable, Equatable, Hashable {
    var id: Int64?
    var name: String
    var description: String?
    var colorHex: String
    var createdAt: Date?
    var updatedAt: Date?
    var isArchived: Bool

    // Organization & Team hierarchy (for cloud sync)
    var organizationId: String?  // UUID as string for Supabase
    var teamId: String?  // UUID as string for Supabase
    var syncUUID: String?  // UUID for Supabase linking

    init(
        id: Int64? = nil,
        name: String,
        description: String? = nil,
        colorHex: String = "#6B4C9A",
        createdAt: Date? = nil,
        updatedAt: Date? = nil,
        isArchived: Bool = false,
        organizationId: String? = nil,
        teamId: String? = nil,
        syncUUID: String? = nil
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.colorHex = colorHex
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.isArchived = isArchived
        self.organizationId = organizationId
        self.teamId = teamId
        self.syncUUID = syncUUID
    }

    var color: Color {
        Color(hex: colorHex)
    }

    static func == (lhs: Project, rhs: Project) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    // Default project for migration
    static var defaultProject: Project {
        Project(
            name: "My Roadmap",
            description: "Default project",
            colorHex: "#6B4C9A"
        )
    }
}

// Available project colors
extension Project {
    static let availableColors: [(name: String, hex: String)] = [
        ("Plum", "#6B4C9A"),
        ("Ocean", "#2E7D9B"),
        ("Forest", "#4A7C59"),
        ("Sunset", "#D4763B"),
        ("Berry", "#9B4C6B"),
        ("Slate", "#5A6B7A"),
        ("Coral", "#E07A5F"),
        ("Teal", "#3D9B8F")
    ]
}
