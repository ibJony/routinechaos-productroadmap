import Foundation
import SwiftUI

@MainActor
class RoadmapStore: ObservableObject {
    @Published var cards: [Card] = []
    @Published var selectedCard: Card?
    @Published var isEditing = false
    @Published var editingStage: CardStage?

    private let databaseService = DatabaseService.shared

    init() {
        loadCards()
    }

    func loadCards() {
        cards = databaseService.getAllCards()
    }

    func cards(for stage: CardStage) -> [Card] {
        cards.filter { $0.stage == stage }
            .sorted { ($0.sortOrder, $0.createdAt ?? Date.distantPast) < ($1.sortOrder, $1.createdAt ?? Date.distantPast) }
    }

    func createCard(_ card: Card) {
        if let newCard = databaseService.createCard(card) {
            cards.append(newCard)
        }
    }

    func updateCard(_ card: Card) {
        if databaseService.updateCard(card) {
            if let index = cards.firstIndex(where: { $0.id == card.id }) {
                cards[index] = card
            }
        }
    }

    func deleteCard(_ card: Card) {
        if databaseService.deleteCard(card) {
            cards.removeAll { $0.id == card.id }
        }
    }

    func moveCard(_ card: Card, to stage: CardStage) {
        var updatedCard = card
        updatedCard.stage = stage
        updateCard(updatedCard)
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
    }

    // MARK: - Import/Export

    func importFromExistingWebApp(path: String) {
        let importedCards = databaseService.loadFromExistingDatabase(at: path)
        for card in importedCards {
            if let newCard = databaseService.createCard(card) {
                cards.append(newCard)
            }
        }
    }

    func exportToJSON() -> String? {
        return databaseService.exportAllCards()
    }

    func importFromJSON(_ json: String) {
        let importedCards = databaseService.importCards(from: json)
        cards.append(contentsOf: importedCards)
    }

    // MARK: - Card Modal

    func addCard(to stage: CardStage) {
        editingStage = stage
        selectedCard = Card(stage: stage, title: "")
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

    func saveCard(_ card: Card) {
        if card.id != nil {
            updateCard(card)
        } else {
            createCard(card)
        }
        closeEditor()
    }

    func deleteSelectedCard() {
        if let card = selectedCard {
            deleteCard(card)
        }
        closeEditor()
    }
}
