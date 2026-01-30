import SwiftUI

// MARK: - Strategic Priority

struct StrategicPriority: Identifiable, Codable, Equatable {
    var id: Int64?
    var projectId: Int64
    var name: String
    var description: String?
    var colorHex: String
    var sortOrder: Int
    var isActive: Bool
    var createdAt: Date?
    var updatedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case projectId = "project_id"
        case name
        case description
        case colorHex = "color_hex"
        case sortOrder = "sort_order"
        case isActive = "is_active"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    init(
        id: Int64? = nil,
        projectId: Int64,
        name: String,
        description: String? = nil,
        colorHex: String = "#6366F1",
        sortOrder: Int = 0,
        isActive: Bool = true,
        createdAt: Date? = nil,
        updatedAt: Date? = nil
    ) {
        self.id = id
        self.projectId = projectId
        self.name = name
        self.description = description
        self.colorHex = colorHex
        self.sortOrder = sortOrder
        self.isActive = isActive
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var color: Color {
        Color(hex: colorHex)
    }

    static func == (lhs: StrategicPriority, rhs: StrategicPriority) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Default Priority Colors

extension StrategicPriority {
    static let defaultColors: [String] = [
        "#6366F1",  // Indigo
        "#8B5CF6",  // Violet
        "#EC4899",  // Pink
        "#EF4444",  // Red
        "#F97316",  // Orange
        "#EAB308",  // Yellow
        "#22C55E",  // Green
        "#14B8A6",  // Teal
        "#0EA5E9",  // Sky
        "#6B7280",  // Gray
    ]

    static func suggestedPriorities(for projectId: Int64) -> [StrategicPriority] {
        [
            StrategicPriority(
                projectId: projectId,
                name: "User Growth",
                description: "Initiatives focused on acquiring and retaining users",
                colorHex: "#22C55E",
                sortOrder: 0
            ),
            StrategicPriority(
                projectId: projectId,
                name: "Revenue",
                description: "Initiatives that drive revenue and monetization",
                colorHex: "#EAB308",
                sortOrder: 1
            ),
            StrategicPriority(
                projectId: projectId,
                name: "Platform Quality",
                description: "Performance, reliability, and technical debt",
                colorHex: "#0EA5E9",
                sortOrder: 2
            ),
            StrategicPriority(
                projectId: projectId,
                name: "Innovation",
                description: "New capabilities and experimental features",
                colorHex: "#8B5CF6",
                sortOrder: 3
            ),
        ]
    }
}

// MARK: - Card Priority Link

struct CardPriorityLink: Identifiable, Codable, Equatable {
    var cardId: Int64
    var priorityId: Int64

    var id: String { "\(cardId)-\(priorityId)" }

    enum CodingKeys: String, CodingKey {
        case cardId = "card_id"
        case priorityId = "priority_id"
    }

    init(cardId: Int64, priorityId: Int64) {
        self.cardId = cardId
        self.priorityId = priorityId
    }
}
