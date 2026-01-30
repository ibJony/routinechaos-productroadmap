import Foundation
import SwiftUI

@MainActor
class RoadmapStore: ObservableObject {
    // Projects
    @Published var projects: [Project] = []
    @Published var selectedProject: Project?

    // Cards
    @Published var cards: [Card] = []
    @Published var selectedCard: Card?
    @Published var isEditing = false
    @Published var editingStage: CardStage?

    // Loading state
    @Published var isLoading = false

    private let databaseService = DatabaseService.shared
    private let toastManager = ToastManager.shared

    init() {
        // Listen for database changes (user switch)
        NotificationCenter.default.addObserver(
            forName: DatabaseService.databaseDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.loadProjects()
            }
        }

        loadProjects()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Project Management

    func loadProjects() {
        isLoading = true
        do {
            projects = try databaseService.getAllProjects()
            if selectedProject == nil {
                selectedProject = try databaseService.getDefaultProject()
            }
            loadCards()
        } catch {
            toastManager.showError("Failed to load projects", message: error.localizedDescription)
        }
        isLoading = false
    }

    func selectProject(_ project: Project) {
        selectedProject = project
        loadCards()
    }

    func createProject(name: String, description: String? = nil, colorHex: String = "#6B4C9A") {
        let project = Project(name: name, description: description, colorHex: colorHex)
        do {
            let newProject = try databaseService.createProject(project)
            projects.append(newProject)
            selectedProject = newProject
            loadCards()
            toastManager.showSuccess("Project created", message: name)
        } catch {
            toastManager.showError("Failed to create project", message: error.localizedDescription)
        }
    }

    func updateProject(_ project: Project) {
        do {
            try databaseService.updateProject(project)
            if let index = projects.firstIndex(where: { $0.id == project.id }) {
                projects[index] = project
            }
            if selectedProject?.id == project.id {
                selectedProject = project
            }
            toastManager.showSuccess("Project updated")
        } catch {
            toastManager.showError("Failed to update project", message: error.localizedDescription)
        }
    }

    func deleteProject(_ project: Project) {
        guard projects.count > 1 else {
            toastManager.showWarning("Cannot delete", message: "You must have at least one project")
            return
        }

        do {
            try databaseService.deleteProject(project)
            projects.removeAll { $0.id == project.id }
            if selectedProject?.id == project.id {
                selectedProject = projects.first
                loadCards()
            }
            toastManager.showSuccess("Project deleted")
        } catch {
            toastManager.showError("Failed to delete project", message: error.localizedDescription)
        }
    }

    // MARK: - Card Management

    func loadCards() {
        guard let projectId = selectedProject?.id else {
            cards = []
            return
        }

        do {
            cards = try databaseService.getCards(forProject: projectId)
        } catch {
            toastManager.showError("Failed to load cards", message: error.localizedDescription)
            cards = []
        }
    }

    func cards(for stage: CardStage) -> [Card] {
        cards.filter { $0.stage == stage }
            .sorted { $0.sortOrder < $1.sortOrder }
    }

    func createCard(_ card: Card) {
        var newCard = card
        newCard.projectId = selectedProject?.id

        do {
            let createdCard = try databaseService.createCard(newCard) as Card
            cards.append(createdCard)
            toastManager.showSuccess("Card created")
        } catch {
            toastManager.showError("Failed to create card", message: error.localizedDescription)
        }
    }

    func updateCard(_ card: Card) {
        do {
            try databaseService.updateCard(card) as Void
            if let index = cards.firstIndex(where: { $0.id == card.id }) {
                cards[index] = card
            }
        } catch {
            toastManager.showError("Failed to update card", message: error.localizedDescription)
        }
    }

    func deleteCard(_ card: Card) {
        do {
            try databaseService.deleteCard(card) as Void
            cards.removeAll { $0.id == card.id }
            toastManager.showSuccess("Card deleted")
        } catch {
            toastManager.showError("Failed to delete card", message: error.localizedDescription)
        }
    }

    func moveCard(_ card: Card, to stage: CardStage) {
        let previousStage = card.stage

        var updatedCard = card
        updatedCard.stage = stage

        // Get max sort order for new stage
        let maxOrder = cards(for: stage).map(\.sortOrder).max() ?? -1
        updatedCard.sortOrder = maxOrder + 1

        updateCard(updatedCard)

        // Record stage change for analytics
        if let cardId = card.id {
            try? AnalyticsService.shared.recordStageChange(
                cardId: cardId,
                from: previousStage,
                to: stage
            )
        }
    }

    func reorderCard(_ card: Card, before targetCard: Card?) {
        guard card.id != targetCard?.id else { return }

        var stageCards = cards(for: card.stage)

        // Remove the card from its current position
        stageCards.removeAll { $0.id == card.id }

        // Find the target position
        if let targetCard = targetCard,
           let targetIndex = stageCards.firstIndex(where: { $0.id == targetCard.id }) {
            stageCards.insert(card, at: targetIndex)
        } else {
            stageCards.append(card)
        }

        // Update sort orders
        for (index, var stageCard) in stageCards.enumerated() {
            stageCard.sortOrder = index
            updateCard(stageCard)
        }

        // Persist all sort orders in a single transaction
        do {
            try databaseService.updateCardSortOrders(stageCards.enumerated().map { index, card in
                var updated = card
                updated.sortOrder = index
                return updated
            })
        } catch {
            toastManager.showError("Failed to save order", message: error.localizedDescription)
        }
    }

    // MARK: - Import/Export

    func importFromExistingWebApp(path: String) {
        guard let projectId = selectedProject?.id else {
            toastManager.showError("No project selected")
            return
        }

        let importedCards = databaseService.loadFromExistingDatabase(at: path)
        var importCount = 0
        for var card in importedCards {
            card.projectId = projectId
            if let newCard = databaseService.createCard(card) {
                cards.append(newCard)
                importCount += 1
            }
        }

        if importCount > 0 {
            toastManager.showSuccess("Import complete", message: "\(importCount) cards imported")
        } else if importedCards.isEmpty {
            toastManager.showWarning("No cards found", message: "The database contains no cards to import")
        }
    }

    func exportToJSON() -> String? {
        return databaseService.exportAllCards()
    }

    func importFromJSON(_ json: String) {
        guard let projectId = selectedProject?.id else {
            toastManager.showError("No project selected")
            return
        }

        do {
            let importedCards = try databaseService.importCards(from: json, toProject: projectId)
            cards.append(contentsOf: importedCards)
            toastManager.showSuccess("Import complete", message: "\(importedCards.count) cards imported")
        } catch {
            toastManager.showError("Import failed", message: error.localizedDescription)
        }
    }

    // MARK: - Card Modal

    func addCard(to stage: CardStage) {
        editingStage = stage
        selectedCard = Card(projectId: selectedProject?.id, stage: stage, title: "")
        isEditing = true
    }

    func editCard(_ card: Card) {
        selectedCard = card
        editingStage = card.stage
        isEditing = true
    }

    func closeEditor() {
        selectedCard = nil
        editingStage = nil
        isEditing = false
    }

    func saveCard(_ card: Card, skipValidation: Bool = false) {
        // Validate if not skipping
        if !skipValidation, let error = card.validate() {
            toastManager.showError(error)
            return
        }

        var cardToSave = card
        cardToSave.projectId = selectedProject?.id

        if card.id != nil {
            updateCard(cardToSave)
        } else {
            createCard(cardToSave)
        }
        closeEditor()
    }

    func deleteSelectedCard() {
        if let card = selectedCard {
            deleteCard(card)
        }
        closeEditor()
    }

    // MARK: - Card Transfer

    func transferCard(_ card: Card, to project: Project) {
        guard let projectId = project.id, projectId != card.projectId else { return }

        var updatedCard = card
        updatedCard.projectId = projectId

        // Calculate new sort order in target project
        do {
            let targetCards = try databaseService.getCards(forProject: projectId)
            let maxOrder = targetCards.filter { $0.stage == card.stage }.map(\.sortOrder).max() ?? -1
            updatedCard.sortOrder = maxOrder + 1

            try databaseService.updateCard(updatedCard) as Void

            // Remove from current cards array (it's now in another project)
            cards.removeAll { $0.id == card.id }

            toastManager.showSuccess("Card transferred", message: "Moved to \(project.name)")
        } catch {
            toastManager.showError("Failed to transfer card", message: error.localizedDescription)
        }
    }
}
