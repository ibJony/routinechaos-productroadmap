import Foundation
import SwiftUI
import CoreTransferable
import UniformTypeIdentifiers

enum CardStage: String, CaseIterable, Codable, Identifiable {
    case exploration
    case prototyping
    case production
    case ideas
    case compost

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .exploration: return "Exploration"
        case .prototyping: return "Prototyping"
        case .production: return "Production"
        case .ideas: return "Ideas"
        case .compost: return "Compost"
        }
    }

    var isRoadmapStage: Bool {
        switch self {
        case .exploration, .prototyping, .production:
            return true
        case .ideas, .compost:
            return false
        }
    }
}

struct Card: Identifiable, Codable, Equatable, Hashable {
    var id: Int64?
    var projectId: Int64?
    var stage: CardStage
    var title: String

    // Ideas-specific fields
    var ideaDescription: String?
    var ideaContext: String?

    // Initiative fields (Exploration, Prototyping, Production)
    var problemDefinition: String?
    var valueExplanation: String?

    // Prototyping and Production
    var successMetrics: String?

    // Prototyping only
    var possibleSolutions: String?

    // Production only
    var solutionRequirements: String?

    // Compost-specific fields
    var compostReason: String?
    var lessonsLearned: String?

    // Timestamps
    var createdAt: Date?
    var updatedAt: Date?

    // Ordering (persisted to database)
    var sortOrder: Int = 0

    init(
        id: Int64? = nil,
        projectId: Int64? = nil,
        stage: CardStage,
        title: String,
        ideaDescription: String? = nil,
        ideaContext: String? = nil,
        problemDefinition: String? = nil,
        valueExplanation: String? = nil,
        successMetrics: String? = nil,
        possibleSolutions: String? = nil,
        solutionRequirements: String? = nil,
        compostReason: String? = nil,
        lessonsLearned: String? = nil,
        createdAt: Date? = nil,
        updatedAt: Date? = nil,
        sortOrder: Int = 0
    ) {
        self.id = id
        self.projectId = projectId
        self.stage = stage
        self.title = title
        self.ideaDescription = ideaDescription
        self.ideaContext = ideaContext
        self.problemDefinition = problemDefinition
        self.valueExplanation = valueExplanation
        self.successMetrics = successMetrics
        self.possibleSolutions = possibleSolutions
        self.solutionRequirements = solutionRequirements
        self.compostReason = compostReason
        self.lessonsLearned = lessonsLearned
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.sortOrder = sortOrder
    }

    var preview: String {
        switch stage {
        case .ideas:
            return ideaDescription ?? ""
        case .exploration, .prototyping, .production:
            return problemDefinition ?? valueExplanation ?? ""
        case .compost:
            return compostReason ?? lessonsLearned ?? ""
        }
    }

    static func == (lhs: Card, rhs: Card) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

// For drag and drop
extension Card: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .card)
    }
}

extension UTType {
    static var card: UTType {
        UTType(exportedAs: "com.rmlab.roadmap.card")
    }
}
