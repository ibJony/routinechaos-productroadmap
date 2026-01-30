import Foundation

enum AppError: LocalizedError, Identifiable {
    case databaseError(String)
    case validationError(String)
    case importError(String)
    case exportError(String)
    case networkError(String)
    case authError(String)
    case unknown(String)

    var id: String { localizedDescription }

    var errorDescription: String? {
        switch self {
        case .databaseError(let message):
            return "Database Error: \(message)"
        case .validationError(let message):
            return "Validation Error: \(message)"
        case .importError(let message):
            return "Import Error: \(message)"
        case .exportError(let message):
            return "Export Error: \(message)"
        case .networkError(let message):
            return "Network Error: \(message)"
        case .authError(let message):
            return "Authorization Error: \(message)"
        case .unknown(let message):
            return "Error: \(message)"
        }
    }

    var title: String {
        switch self {
        case .databaseError: return "Database Error"
        case .validationError: return "Validation Error"
        case .importError: return "Import Error"
        case .exportError: return "Export Error"
        case .networkError: return "Network Error"
        case .authError: return "Authorization Error"
        case .unknown: return "Error"
        }
    }

    var message: String {
        switch self {
        case .databaseError(let msg),
             .validationError(let msg),
             .importError(let msg),
             .exportError(let msg),
             .networkError(let msg),
             .authError(let msg),
             .unknown(let msg):
            return msg
        }
    }
}

// Card validation
extension Card {
    func validate() -> AppError? {
        // Title is required for all cards
        if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return .validationError("Title is required")
        }

        // Stage-specific validation
        switch stage {
        case .ideas:
            // Ideas just need a title, description is optional
            break

        case .exploration:
            if (problemDefinition ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return .validationError("Problem Definition is required for Exploration stage")
            }

        case .prototyping:
            if (problemDefinition ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return .validationError("Problem Definition is required for Prototyping stage")
            }
            if (successMetrics ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return .validationError("Success Metrics are required for Prototyping stage")
            }

        case .production:
            if (problemDefinition ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return .validationError("Problem Definition is required for Production stage")
            }
            if (successMetrics ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return .validationError("Success Metrics are required for Production stage")
            }
            if (solutionRequirements ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return .validationError("Solution Requirements are required for Production stage")
            }

        case .compost:
            if (compostReason ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return .validationError("Reason for composting is required")
            }
        }

        return nil
    }

    var isValid: Bool {
        validate() == nil
    }
}