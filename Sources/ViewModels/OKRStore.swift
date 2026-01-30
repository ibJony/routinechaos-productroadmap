import Foundation
import SwiftUI

@MainActor
class OKRStore: ObservableObject {
    @Published var objectives: [Objective] = []
    @Published var selectedObjective: Objective?
    @Published var isLoading = false

    private let databaseService = DatabaseService.shared
    private let toastManager = ToastManager.shared

    // MARK: - Load Objectives

    func loadObjectives(forProject projectId: Int64) {
        isLoading = true
        do {
            objectives = try databaseService.getObjectives(forProject: projectId)
        } catch {
            toastManager.showError("Failed to load OKRs", message: error.localizedDescription)
            objectives = []
        }
        isLoading = false
    }

    // MARK: - Objective CRUD

    func createObjective(_ objective: Objective) {
        do {
            let newObjective = try databaseService.createObjective(objective)
            objectives.insert(newObjective, at: 0)
            toastManager.showSuccess("Objective created")
        } catch {
            toastManager.showError("Failed to create objective", message: error.localizedDescription)
        }
    }

    func updateObjective(_ objective: Objective) {
        do {
            try databaseService.updateObjective(objective)
            if let index = objectives.firstIndex(where: { $0.id == objective.id }) {
                objectives[index] = objective
            }
        } catch {
            toastManager.showError("Failed to update objective", message: error.localizedDescription)
        }
    }

    func deleteObjective(_ objective: Objective) {
        do {
            try databaseService.deleteObjective(objective)
            objectives.removeAll { $0.id == objective.id }
            toastManager.showSuccess("Objective deleted")
        } catch {
            toastManager.showError("Failed to delete objective", message: error.localizedDescription)
        }
    }

    // MARK: - Key Result CRUD

    func createKeyResult(_ keyResult: KeyResult, for objective: Objective) {
        do {
            let newKR = try databaseService.createKeyResult(keyResult)
            if let index = objectives.firstIndex(where: { $0.id == objective.id }) {
                objectives[index].keyResults.append(newKR)
            }
            toastManager.showSuccess("Key Result added")
        } catch {
            toastManager.showError("Failed to create key result", message: error.localizedDescription)
        }
    }

    func updateKeyResult(_ keyResult: KeyResult) {
        do {
            try databaseService.updateKeyResult(keyResult)

            // Update in the objectives array
            for (objIndex, obj) in objectives.enumerated() {
                if let krIndex = obj.keyResults.firstIndex(where: { $0.id == keyResult.id }) {
                    objectives[objIndex].keyResults[krIndex] = keyResult
                    break
                }
            }
        } catch {
            toastManager.showError("Failed to update key result", message: error.localizedDescription)
        }
    }

    func deleteKeyResult(_ keyResult: KeyResult) {
        do {
            try databaseService.deleteKeyResult(keyResult)

            // Remove from objectives array
            for (objIndex, obj) in objectives.enumerated() {
                if let krIndex = obj.keyResults.firstIndex(where: { $0.id == keyResult.id }) {
                    objectives[objIndex].keyResults.remove(at: krIndex)
                    break
                }
            }
            toastManager.showSuccess("Key Result deleted")
        } catch {
            toastManager.showError("Failed to delete key result", message: error.localizedDescription)
        }
    }

    func updateKeyResultProgress(_ keyResult: KeyResult, newValue: Double) {
        var updated = keyResult
        updated.currentValue = newValue

        // Auto-update status based on progress
        let progress = updated.progressPercentage
        if progress >= 100 {
            updated.status = .achieved
        } else if progress >= 70 {
            updated.status = .onTrack
        } else if progress >= 40 {
            updated.status = .atRisk
        } else {
            updated.status = .behind
        }

        updateKeyResult(updated)
    }

    // MARK: - Card-KR Links

    func linkCard(_ cardId: Int64, to keyResult: KeyResult, weight: Double = 1.0) {
        guard let krId = keyResult.id else { return }
        do {
            try databaseService.linkCardToKeyResult(cardId: cardId, keyResultId: krId, weight: weight)
            toastManager.showSuccess("Card linked to Key Result")
        } catch {
            toastManager.showError("Failed to link card", message: error.localizedDescription)
        }
    }

    func unlinkCard(_ cardId: Int64, from keyResult: KeyResult) {
        guard let krId = keyResult.id else { return }
        do {
            try databaseService.unlinkCardFromKeyResult(cardId: cardId, keyResultId: krId)
        } catch {
            toastManager.showError("Failed to unlink card", message: error.localizedDescription)
        }
    }

    func getLinkedKeyResults(forCard cardId: Int64) -> [KeyResult] {
        do {
            return try databaseService.getLinkedKeyResults(forCard: cardId)
        } catch {
            return []
        }
    }

    // MARK: - Stage Criteria

    func getStageCriteria(projectId: Int64?, from: CardStage, to: CardStage) -> [StageCriteria] {
        do {
            return try databaseService.getStageCriteria(projectId: projectId, from: from, to: to)
        } catch {
            return StageCriteria.criteriaFor(from: from, to: to)
        }
    }

    func saveStageCriteria(_ criteria: [StageCriteria], forProject projectId: Int64?) {
        do {
            try databaseService.saveStageCriteria(criteria, forProject: projectId)
            toastManager.showSuccess("Stage criteria saved")
        } catch {
            toastManager.showError("Failed to save criteria", message: error.localizedDescription)
        }
    }
}
