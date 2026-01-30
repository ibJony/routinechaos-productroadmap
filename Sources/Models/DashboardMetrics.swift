import Foundation
import SwiftUI

// MARK: - Time Period

enum TimePeriod: String, CaseIterable {
    case week = "Week"
    case month = "Month"
    case quarter = "Quarter"
    case year = "Year"
    case allTime = "All Time"
    case custom = "Custom"

    var dateRange: (start: Date, end: Date) {
        let calendar = Calendar.current
        let now = Date()

        switch self {
        case .week:
            let start = calendar.date(byAdding: .day, value: -7, to: now)!
            return (start, now)
        case .month:
            let start = calendar.date(byAdding: .month, value: -1, to: now)!
            return (start, now)
        case .quarter:
            let start = calendar.date(byAdding: .month, value: -3, to: now)!
            return (start, now)
        case .year:
            let start = calendar.date(byAdding: .year, value: -1, to: now)!
            return (start, now)
        case .allTime, .custom:
            let start = calendar.date(byAdding: .year, value: -10, to: now)!
            return (start, now)
        }
    }
}

// MARK: - Dashboard Metrics

struct DashboardMetrics {
    var period: TimePeriod
    var startDate: Date
    var endDate: Date

    // Initiative metrics
    var totalInitiatives: Int = 0
    var initiativesShipped: Int = 0  // Reached Production
    var initiativesInProgress: Int = 0
    var initiativesComposted: Int = 0

    // Stage distribution
    var ideasCount: Int = 0
    var explorationCount: Int = 0
    var prototypingCount: Int = 0
    var productionCount: Int = 0
    var compostCount: Int = 0

    // Stage flow
    var stageTransitions: [StageTransitionData] = []
    var averageTimeInStage: [CardStage: TimeInterval] = [:]

    // OKR metrics
    var totalObjectives: Int = 0
    var objectivesAchieved: Int = 0
    var keyResultsTotal: Int = 0
    var keyResultsAchieved: Int = 0
    var averageKRProgress: Double = 0

    // Velocity
    var cardsCreatedThisPeriod: Int = 0
    var cardsMovedThisPeriod: Int = 0

    // Strategic Priorities metrics
    var priorityDistribution: [PriorityMetric] = []
    var totalPriorities: Int = 0
    var cardsWithPriority: Int = 0
    var cardsWithoutPriority: Int = 0

    init(period: TimePeriod = .month) {
        self.period = period
        let range = period.dateRange
        self.startDate = range.start
        self.endDate = range.end
    }

    var shippingRate: Double {
        guard totalInitiatives > 0 else { return 0 }
        return Double(initiativesShipped) / Double(totalInitiatives) * 100
    }

    var compostRate: Double {
        guard totalInitiatives > 0 else { return 0 }
        return Double(initiativesComposted) / Double(totalInitiatives) * 100
    }
}

// MARK: - Stage Transition Data

struct StageTransitionData: Identifiable {
    let id = UUID()
    let fromStage: CardStage?
    let toStage: CardStage
    let count: Int
    let averageDays: Double
}

// MARK: - Stage Change Record

struct StageChangeRecord: Identifiable, Codable {
    var id: Int64?
    var cardId: Int64
    var fromStage: CardStage?
    var toStage: CardStage
    var changedAt: Date
    var changedBy: String?
    var notes: String?
    var criteriaMet: [Int64]?

    enum CodingKeys: String, CodingKey {
        case id
        case cardId = "card_id"
        case fromStage = "from_stage"
        case toStage = "to_stage"
        case changedAt = "changed_at"
        case changedBy = "changed_by"
        case notes
        case criteriaMet = "criteria_met"
    }
}

// MARK: - Key Result Progress History

struct KRProgressHistory: Identifiable, Codable {
    var id: Int64?
    var keyResultId: Int64
    var value: Double
    var recordedAt: Date
    var notes: String?

    enum CodingKeys: String, CodingKey {
        case id
        case keyResultId = "key_result_id"
        case value
        case recordedAt = "recorded_at"
        case notes
    }
}

// MARK: - Timeline Data Point

struct TimelineDataPoint: Identifiable {
    let id = UUID()
    let date: Date
    let stage: CardStage
    let count: Int
}

// MARK: - Achievement

struct Achievement: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let date: Date
    let type: AchievementType
}

enum AchievementType {
    case shipped
    case keyResultAchieved
    case objectiveCompleted

    var icon: String {
        switch self {
        case .shipped: return "shippingbox.fill"
        case .keyResultAchieved: return "checkmark.circle.fill"
        case .objectiveCompleted: return "star.fill"
        }
    }
}

// MARK: - Priority Metric

struct PriorityMetric: Identifiable {
    let id: Int64
    let name: String
    let colorHex: String
    let cardCount: Int
    let inProgressCount: Int  // Exploration + Prototyping
    let shippedCount: Int     // Production
    let compostedCount: Int   // Compost

    var color: Color {
        Color(hex: colorHex)
    }
}
