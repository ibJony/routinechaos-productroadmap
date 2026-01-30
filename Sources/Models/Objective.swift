import Foundation

// MARK: - Objective Status

enum ObjectiveStatus: String, Codable, CaseIterable {
    case active
    case achieved
    case missed
    case cancelled

    var displayName: String {
        switch self {
        case .active: return "Active"
        case .achieved: return "Achieved"
        case .missed: return "Missed"
        case .cancelled: return "Cancelled"
        }
    }

    var icon: String {
        switch self {
        case .active: return "target"
        case .achieved: return "checkmark.circle.fill"
        case .missed: return "xmark.circle.fill"
        case .cancelled: return "minus.circle.fill"
        }
    }
}

// MARK: - Objective

struct Objective: Identifiable, Codable, Equatable {
    var id: Int64?
    var projectId: Int64
    var title: String
    var description: String?
    var timeFrame: String?  // "Q1 2026", "H1 2026", etc.
    var startDate: Date?
    var endDate: Date?
    var status: ObjectiveStatus
    var createdAt: Date?
    var updatedAt: Date?

    // Loaded separately
    var keyResults: [KeyResult] = []

    enum CodingKeys: String, CodingKey {
        case id
        case projectId = "project_id"
        case title
        case description
        case timeFrame = "time_frame"
        case startDate = "start_date"
        case endDate = "end_date"
        case status
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    init(
        id: Int64? = nil,
        projectId: Int64,
        title: String,
        description: String? = nil,
        timeFrame: String? = nil,
        startDate: Date? = nil,
        endDate: Date? = nil,
        status: ObjectiveStatus = .active,
        createdAt: Date? = nil,
        updatedAt: Date? = nil,
        keyResults: [KeyResult] = []
    ) {
        self.id = id
        self.projectId = projectId
        self.title = title
        self.description = description
        self.timeFrame = timeFrame
        self.startDate = startDate
        self.endDate = endDate
        self.status = status
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.keyResults = keyResults
    }

    var overallProgress: Double {
        guard !keyResults.isEmpty else { return 0 }
        let totalProgress = keyResults.map(\.progressPercentage).reduce(0, +)
        return totalProgress / Double(keyResults.count)
    }

    var isOnTrack: Bool {
        keyResults.allSatisfy { $0.status == .onTrack || $0.status == .achieved }
    }

    static func == (lhs: Objective, rhs: Objective) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Time Frame Helpers

extension Objective {
    static let commonTimeFrames: [String] = [
        "Q1 2025", "Q2 2025", "Q3 2025", "Q4 2025",
        "Q1 2026", "Q2 2026", "Q3 2026", "Q4 2026",
        "H1 2025", "H2 2025",
        "H1 2026", "H2 2026",
        "FY 2025", "FY 2026"
    ]
}
