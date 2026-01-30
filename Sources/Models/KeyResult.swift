import Foundation

// MARK: - Measurement Type

enum MeasurementType: String, Codable, CaseIterable {
    case increase
    case decrease
    case maintain

    var displayName: String {
        switch self {
        case .increase: return "Increase to"
        case .decrease: return "Decrease to"
        case .maintain: return "Maintain at"
        }
    }

    var icon: String {
        switch self {
        case .increase: return "arrow.up"
        case .decrease: return "arrow.down"
        case .maintain: return "equal"
        }
    }
}

// MARK: - Key Result Status

enum KeyResultStatus: String, Codable, CaseIterable {
    case onTrack = "on_track"
    case atRisk = "at_risk"
    case behind
    case achieved

    var displayName: String {
        switch self {
        case .onTrack: return "On Track"
        case .atRisk: return "At Risk"
        case .behind: return "Behind"
        case .achieved: return "Achieved"
        }
    }

    var icon: String {
        switch self {
        case .onTrack: return "checkmark.circle"
        case .atRisk: return "exclamationmark.triangle"
        case .behind: return "xmark.circle"
        case .achieved: return "star.fill"
        }
    }
}

// MARK: - Key Result

struct KeyResult: Identifiable, Codable, Equatable {
    var id: Int64?
    var objectiveId: Int64
    var title: String
    var targetValue: Double
    var currentValue: Double
    var unitOfMeasure: String?  // "%", "users", "$", etc.
    var measurementType: MeasurementType
    var status: KeyResultStatus
    var createdAt: Date?
    var updatedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case objectiveId = "objective_id"
        case title
        case targetValue = "target_value"
        case currentValue = "current_value"
        case unitOfMeasure = "unit_of_measure"
        case measurementType = "measurement_type"
        case status
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    init(
        id: Int64? = nil,
        objectiveId: Int64,
        title: String,
        targetValue: Double,
        currentValue: Double = 0,
        unitOfMeasure: String? = nil,
        measurementType: MeasurementType = .increase,
        status: KeyResultStatus = .onTrack,
        createdAt: Date? = nil,
        updatedAt: Date? = nil
    ) {
        self.id = id
        self.objectiveId = objectiveId
        self.title = title
        self.targetValue = targetValue
        self.currentValue = currentValue
        self.unitOfMeasure = unitOfMeasure
        self.measurementType = measurementType
        self.status = status
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var progressPercentage: Double {
        guard targetValue != 0 else { return 0 }

        switch measurementType {
        case .increase:
            return min(100, (currentValue / targetValue) * 100)
        case .decrease:
            // For decrease, progress is inverse (lower is better)
            if currentValue <= targetValue {
                return 100
            }
            let startValue = currentValue * 2 - targetValue  // Assume starting from double the target
            return max(0, (1 - (currentValue - targetValue) / (startValue - targetValue)) * 100)
        case .maintain:
            // For maintain, being at target is 100%
            let variance = abs(currentValue - targetValue) / targetValue
            return max(0, (1 - variance) * 100)
        }
    }

    var formattedTarget: String {
        if let unit = unitOfMeasure {
            if unit == "%" {
                return "\(Int(targetValue))%"
            } else if unit == "$" {
                return "$\(formatNumber(targetValue))"
            }
            return "\(formatNumber(targetValue)) \(unit)"
        }
        return formatNumber(targetValue)
    }

    var formattedCurrent: String {
        if let unit = unitOfMeasure {
            if unit == "%" {
                return "\(Int(currentValue))%"
            } else if unit == "$" {
                return "$\(formatNumber(currentValue))"
            }
            return "\(formatNumber(currentValue)) \(unit)"
        }
        return formatNumber(currentValue)
    }

    private func formatNumber(_ value: Double) -> String {
        if value >= 1_000_000 {
            return String(format: "%.1fM", value / 1_000_000)
        } else if value >= 1_000 {
            return String(format: "%.1fK", value / 1_000)
        } else if value == floor(value) {
            return String(format: "%.0f", value)
        }
        return String(format: "%.1f", value)
    }

    static func == (lhs: KeyResult, rhs: KeyResult) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Card-KeyResult Link

struct CardKeyResultLink: Identifiable, Codable, Equatable {
    var cardId: Int64
    var keyResultId: Int64
    var contributionWeight: Double

    var id: String { "\(cardId)-\(keyResultId)" }

    enum CodingKeys: String, CodingKey {
        case cardId = "card_id"
        case keyResultId = "key_result_id"
        case contributionWeight = "contribution_weight"
    }

    init(cardId: Int64, keyResultId: Int64, contributionWeight: Double = 1.0) {
        self.cardId = cardId
        self.keyResultId = keyResultId
        self.contributionWeight = contributionWeight
    }
}
