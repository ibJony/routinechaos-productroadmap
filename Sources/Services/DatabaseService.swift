import Foundation
import SQLite

class DatabaseService {
    static let shared = DatabaseService()

    private var db: Connection?
    private let cardsTable = Table("cards")

    // Column definitions
    private let id = Expression<Int64>("id")
    private let stage = Expression<String>("stage")
    private let title = Expression<String>("title")
    private let data = Expression<String>("data")
    private let createdAt = Expression<String?>("created_at")
    private let updatedAt = Expression<String?>("updated_at")

    private init() {
        setupDatabase()
    }

    private func getAppSupportDirectory() -> URL {
        let fileManager = FileManager.default
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let appDirectory = appSupport.appendingPathComponent("RMLABRoadmap", isDirectory: true)

        if !fileManager.fileExists(atPath: appDirectory.path) {
            try? fileManager.createDirectory(at: appDirectory, withIntermediateDirectories: true)
        }

        return appDirectory
    }

    private func setupDatabase() {
        let dbPath = getAppSupportDirectory().appendingPathComponent("roadmap.db").path

        do {
            db = try Connection(dbPath)
            try createTables()
        } catch {
            print("Database setup error: \(error)")
        }
    }

    private func createTables() throws {
        try db?.run(cardsTable.create(ifNotExists: true) { t in
            t.column(id, primaryKey: .autoincrement)
            t.column(stage)
            t.column(title)
            t.column(data)
            t.column(createdAt, defaultValue: nil)
            t.column(updatedAt, defaultValue: nil)
        })
    }

    // MARK: - CRUD Operations

    func getAllCards() -> [Card] {
        var cards: [Card] = []

        guard let db = db else { return cards }

        do {
            for row in try db.prepare(cardsTable.order(createdAt.desc)) {
                if let card = parseCard(from: row) {
                    cards.append(card)
                }
            }
        } catch {
            print("Error fetching cards: \(error)")
        }

        return cards
    }

    func createCard(_ card: Card) -> Card? {
        guard let db = db else { return nil }

        let cardData = encodeCardData(card)
        let now = ISO8601DateFormatter().string(from: Date())

        do {
            let rowId = try db.run(cardsTable.insert(
                stage <- card.stage.rawValue,
                title <- card.title,
                data <- cardData,
                createdAt <- now,
                updatedAt <- now
            ))

            var newCard = card
            newCard.id = rowId
            newCard.createdAt = Date()
            newCard.updatedAt = Date()
            return newCard
        } catch {
            print("Error creating card: \(error)")
            return nil
        }
    }

    func updateCard(_ card: Card) -> Bool {
        guard let db = db, let cardId = card.id else { return false }

        let cardData = encodeCardData(card)
        let now = ISO8601DateFormatter().string(from: Date())
        let cardRow = cardsTable.filter(id == cardId)

        do {
            try db.run(cardRow.update(
                stage <- card.stage.rawValue,
                title <- card.title,
                data <- cardData,
                updatedAt <- now
            ))
            return true
        } catch {
            print("Error updating card: \(error)")
            return false
        }
    }

    func deleteCard(_ card: Card) -> Bool {
        guard let db = db, let cardId = card.id else { return false }

        let cardRow = cardsTable.filter(id == cardId)

        do {
            try db.run(cardRow.delete())
            return true
        } catch {
            print("Error deleting card: \(error)")
            return false
        }
    }

    // MARK: - Import from existing database

    func importFromExistingDatabase(at path: String) -> [Card] {
        var importedCards: [Card] = []

        do {
            let importDb = try Connection(path)

            for row in try importDb.prepare(cardsTable) {
                if let card = parseCard(from: row) {
                    // Insert into our database
                    if let newCard = createCard(card) {
                        importedCards.append(newCard)
                    }
                }
            }
        } catch {
            print("Error importing database: \(error)")
        }

        return importedCards
    }

    func loadFromExistingDatabase(at path: String) -> [Card] {
        var cards: [Card] = []

        do {
            let importDb = try Connection(path)

            for row in try importDb.prepare(cardsTable.order(createdAt.desc)) {
                if let card = parseCard(from: row) {
                    cards.append(card)
                }
            }
        } catch {
            print("Error loading from database: \(error)")
        }

        return cards
    }

    // MARK: - Helpers

    private func parseCard(from row: Row) -> Card? {
        let stageValue = row[stage]
        guard let cardStage = CardStage(rawValue: stageValue) else { return nil }

        let dataJson = row[data]
        guard let jsonData = dataJson.data(using: .utf8),
              let dataDict = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] else {
            return nil
        }

        let dateFormatter = ISO8601DateFormatter()

        var card = Card(
            id: row[id],
            stage: cardStage,
            title: dataDict["title"] as? String ?? row[title],
            ideaDescription: dataDict["ideaDescription"] as? String,
            ideaContext: dataDict["ideaContext"] as? String,
            problemDefinition: dataDict["problemDefinition"] as? String,
            valueExplanation: dataDict["valueExplanation"] as? String,
            successMetrics: dataDict["successMetrics"] as? String,
            possibleSolutions: dataDict["possibleSolutions"] as? String,
            solutionRequirements: dataDict["solutionRequirements"] as? String,
            compostReason: dataDict["compostReason"] as? String,
            lessonsLearned: dataDict["lessonsLearned"] as? String
        )

        if let createdAtStr = row[createdAt] {
            card.createdAt = dateFormatter.date(from: createdAtStr)
        }
        if let updatedAtStr = row[updatedAt] {
            card.updatedAt = dateFormatter.date(from: updatedAtStr)
        }

        return card
    }

    private func encodeCardData(_ card: Card) -> String {
        var dataDict: [String: Any] = ["title": card.title]

        if let ideaDescription = card.ideaDescription { dataDict["ideaDescription"] = ideaDescription }
        if let ideaContext = card.ideaContext { dataDict["ideaContext"] = ideaContext }
        if let problemDefinition = card.problemDefinition { dataDict["problemDefinition"] = problemDefinition }
        if let valueExplanation = card.valueExplanation { dataDict["valueExplanation"] = valueExplanation }
        if let successMetrics = card.successMetrics { dataDict["successMetrics"] = successMetrics }
        if let possibleSolutions = card.possibleSolutions { dataDict["possibleSolutions"] = possibleSolutions }
        if let solutionRequirements = card.solutionRequirements { dataDict["solutionRequirements"] = solutionRequirements }
        if let compostReason = card.compostReason { dataDict["compostReason"] = compostReason }
        if let lessonsLearned = card.lessonsLearned { dataDict["lessonsLearned"] = lessonsLearned }

        if let jsonData = try? JSONSerialization.data(withJSONObject: dataDict),
           let jsonString = String(data: jsonData, encoding: .utf8) {
            return jsonString
        }

        return "{}"
    }

    // MARK: - Export

    func exportAllCards() -> String? {
        let cards = getAllCards()
        var exportData: [[String: Any]] = []

        for card in cards {
            var cardDict: [String: Any] = [
                "stage": card.stage.rawValue,
                "title": card.title
            ]

            if let id = card.id { cardDict["id"] = id }
            if let ideaDescription = card.ideaDescription { cardDict["ideaDescription"] = ideaDescription }
            if let ideaContext = card.ideaContext { cardDict["ideaContext"] = ideaContext }
            if let problemDefinition = card.problemDefinition { cardDict["problemDefinition"] = problemDefinition }
            if let valueExplanation = card.valueExplanation { cardDict["valueExplanation"] = valueExplanation }
            if let successMetrics = card.successMetrics { cardDict["successMetrics"] = successMetrics }
            if let possibleSolutions = card.possibleSolutions { cardDict["possibleSolutions"] = possibleSolutions }
            if let solutionRequirements = card.solutionRequirements { cardDict["solutionRequirements"] = solutionRequirements }
            if let compostReason = card.compostReason { cardDict["compostReason"] = compostReason }
            if let lessonsLearned = card.lessonsLearned { cardDict["lessonsLearned"] = lessonsLearned }

            if let createdAt = card.createdAt {
                cardDict["createdAt"] = ISO8601DateFormatter().string(from: createdAt)
            }
            if let updatedAt = card.updatedAt {
                cardDict["updatedAt"] = ISO8601DateFormatter().string(from: updatedAt)
            }

            exportData.append(cardDict)
        }

        if let jsonData = try? JSONSerialization.data(withJSONObject: exportData, options: .prettyPrinted),
           let jsonString = String(data: jsonData, encoding: .utf8) {
            return jsonString
        }

        return nil
    }

    func importCards(from jsonString: String) -> [Card] {
        var importedCards: [Card] = []

        guard let jsonData = jsonString.data(using: .utf8),
              let cardsArray = try? JSONSerialization.jsonObject(with: jsonData) as? [[String: Any]] else {
            return importedCards
        }

        for cardDict in cardsArray {
            guard let stageStr = cardDict["stage"] as? String,
                  let stage = CardStage(rawValue: stageStr),
                  let title = cardDict["title"] as? String else {
                continue
            }

            let card = Card(
                stage: stage,
                title: title,
                ideaDescription: cardDict["ideaDescription"] as? String,
                ideaContext: cardDict["ideaContext"] as? String,
                problemDefinition: cardDict["problemDefinition"] as? String,
                valueExplanation: cardDict["valueExplanation"] as? String,
                successMetrics: cardDict["successMetrics"] as? String,
                possibleSolutions: cardDict["possibleSolutions"] as? String,
                solutionRequirements: cardDict["solutionRequirements"] as? String,
                compostReason: cardDict["compostReason"] as? String,
                lessonsLearned: cardDict["lessonsLearned"] as? String
            )

            if let newCard = createCard(card) {
                importedCards.append(newCard)
            }
        }

        return importedCards
    }
}
