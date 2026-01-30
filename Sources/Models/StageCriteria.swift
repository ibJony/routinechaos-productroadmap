import Foundation

struct StageCriteria: Identifiable, Codable, Equatable {
    var id: Int64?
    var projectId: Int64?  // nil = global default
    var fromStage: CardStage
    var toStage: CardStage
    var criteriaTitle: String
    var criteriaDescription: String?
    var isRequired: Bool
    var sortOrder: Int

    enum CodingKeys: String, CodingKey {
        case id
        case projectId = "project_id"
        case fromStage = "from_stage"
        case toStage = "to_stage"
        case criteriaTitle = "criteria_title"
        case criteriaDescription = "criteria_description"
        case isRequired = "is_required"
        case sortOrder = "sort_order"
    }

    init(
        id: Int64? = nil,
        projectId: Int64? = nil,
        fromStage: CardStage,
        toStage: CardStage,
        criteriaTitle: String,
        criteriaDescription: String? = nil,
        isRequired: Bool = true,
        sortOrder: Int = 0
    ) {
        self.id = id
        self.projectId = projectId
        self.fromStage = fromStage
        self.toStage = toStage
        self.criteriaTitle = criteriaTitle
        self.criteriaDescription = criteriaDescription
        self.isRequired = isRequired
        self.sortOrder = sortOrder
    }

    static func == (lhs: StageCriteria, rhs: StageCriteria) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Default Criteria

extension StageCriteria {
    static let defaults: [StageCriteria] = [
        // Ideas -> Exploration
        StageCriteria(
            fromStage: .ideas,
            toStage: .exploration,
            criteriaTitle: "Problem statement drafted",
            criteriaDescription: "A clear description of the user problem being addressed",
            isRequired: true,
            sortOrder: 0
        ),
        StageCriteria(
            fromStage: .ideas,
            toStage: .exploration,
            criteriaTitle: "Initial user research planned",
            criteriaDescription: "Plan for validating the problem with users",
            isRequired: false,
            sortOrder: 1
        ),

        // Exploration -> Prototyping
        StageCriteria(
            fromStage: .exploration,
            toStage: .prototyping,
            criteriaTitle: "Problem validated with users",
            criteriaDescription: "User interviews or surveys confirming the problem exists",
            isRequired: true,
            sortOrder: 0
        ),
        StageCriteria(
            fromStage: .exploration,
            toStage: .prototyping,
            criteriaTitle: "Value proposition defined",
            criteriaDescription: "Clear articulation of the value this will provide to users",
            isRequired: true,
            sortOrder: 1
        ),
        StageCriteria(
            fromStage: .exploration,
            toStage: .prototyping,
            criteriaTitle: "Success metrics identified",
            criteriaDescription: "Measurable criteria for success",
            isRequired: true,
            sortOrder: 2
        ),
        StageCriteria(
            fromStage: .exploration,
            toStage: .prototyping,
            criteriaTitle: "Stakeholder buy-in obtained",
            criteriaDescription: "Key stakeholders have approved moving forward",
            isRequired: false,
            sortOrder: 3
        ),

        // Prototyping -> Production
        StageCriteria(
            fromStage: .prototyping,
            toStage: .production,
            criteriaTitle: "Prototype tested with users",
            criteriaDescription: "User testing completed with positive feedback",
            isRequired: true,
            sortOrder: 0
        ),
        StageCriteria(
            fromStage: .prototyping,
            toStage: .production,
            criteriaTitle: "Solution requirements documented",
            criteriaDescription: "Clear specification of what needs to be built",
            isRequired: true,
            sortOrder: 1
        ),
        StageCriteria(
            fromStage: .prototyping,
            toStage: .production,
            criteriaTitle: "Success metrics baselined",
            criteriaDescription: "Current baseline measured for success metrics",
            isRequired: false,
            sortOrder: 2
        ),
        StageCriteria(
            fromStage: .prototyping,
            toStage: .production,
            criteriaTitle: "Technical feasibility confirmed",
            criteriaDescription: "Engineering has validated the approach is buildable",
            isRequired: true,
            sortOrder: 3
        ),
        StageCriteria(
            fromStage: .prototyping,
            toStage: .production,
            criteriaTitle: "Resource allocation confirmed",
            criteriaDescription: "Team capacity and timeline agreed upon",
            isRequired: false,
            sortOrder: 4
        )
    ]

    static func criteriaFor(from: CardStage, to: CardStage) -> [StageCriteria] {
        defaults.filter { $0.fromStage == from && $0.toStage == to }
            .sorted { $0.sortOrder < $1.sortOrder }
    }
}
