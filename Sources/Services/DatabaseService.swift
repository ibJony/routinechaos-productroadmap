import Foundation
import SQLite

class DatabaseService {
    static let shared = DatabaseService()

    private var db: Connection?
    private let dbQueue = DispatchQueue(label: "com.rmlab.roadmap.database", qos: .userInitiated)
    private var currentUserId: String?

    // Tables
    private let projectsTable = Table("projects")
    private let cardsTable = Table("cards")

    // Project columns
    private let projectId = Expression<Int64>("id")
    private let projectName = Expression<String>("name")
    private let projectDescription = Expression<String?>("description")
    private let projectColorHex = Expression<String>("color_hex")
    private let projectIsArchived = Expression<Bool>("is_archived")
    private let projectCreatedAt = Expression<String?>("created_at")
    private let projectUpdatedAt = Expression<String?>("updated_at")
    private let projectOrganizationId = Expression<String?>("organization_id")
    private let projectTeamId = Expression<String?>("team_id")
    private let projectSyncUUID = Expression<String?>("sync_uuid")

    // Card columns
    private let cardId = Expression<Int64>("id")
    private let cardProjectId = Expression<Int64?>("project_id")
    private let cardStage = Expression<String>("stage")
    private let cardTitle = Expression<String>("title")
    private let cardData = Expression<String>("data")
    private let cardSortOrder = Expression<Int>("sort_order")
    private let cardCreatedAt = Expression<String?>("created_at")
    private let cardUpdatedAt = Expression<String?>("updated_at")

    // Schema version for migrations
    private let schemaVersionKey = "schema_version"
    private let currentSchemaVersion = 7

    // Expose database for OKR service
    func getDatabase() -> Connection? { db }
    func setSchemaVersionPublic(_ version: Int) throws { try setSchemaVersion(version) }

    // Notification for database changes
    static let databaseDidChangeNotification = Notification.Name("DatabaseDidChange")

    private init() {
        setupDatabase(forUserId: nil)
    }

    // MARK: - User-specific Database

    /// Switch to a user-specific database
    func switchUser(_ userId: String?) {
        guard userId != currentUserId else { return }
        setupDatabase(forUserId: userId)
        NotificationCenter.default.post(name: Self.databaseDidChangeNotification, object: nil)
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

    private func getUserDirectory(userId: String?) -> URL {
        let baseDir = getAppSupportDirectory()

        // Use "default" for unauthenticated users, or user ID for authenticated users
        let userFolder = userId ?? "default"
        let userDir = baseDir.appendingPathComponent("users/\(userFolder)", isDirectory: true)

        let fileManager = FileManager.default
        if !fileManager.fileExists(atPath: userDir.path) {
            try? fileManager.createDirectory(at: userDir, withIntermediateDirectories: true)
        }

        return userDir
    }

    private func setupDatabase(forUserId userId: String?) {
        currentUserId = userId
        let dbPath = getUserDirectory(userId: userId).appendingPathComponent("roadmap.db").path

        do {
            db = try Connection(dbPath)
            try runMigrations()
        } catch {
            print("Database setup error: \(error)")
        }
    }

    // MARK: - Migrations

    private func runMigrations() throws {
        let currentVersion = getSchemaVersion()

        if currentVersion < 1 {
            try migrateToV1()
        }
        if currentVersion < 2 {
            try migrateToV2()
        }
        if currentVersion < 3 {
            try migrateToV3()
        }
        if currentVersion < 4 {
            try migrateToV4()
        }
        if currentVersion < 5 {
            try migrateToV5()
        }
        if currentVersion < 6 {
            try migrateToV6()
        }
        if currentVersion < 7 {
            try migrateToV7()
        }
    }

    private func getSchemaVersion() -> Int {
        guard let db = db else { return 0 }
        do {
            let version = try db.scalar("PRAGMA user_version") as? Int64 ?? 0
            return Int(version)
        } catch {
            return 0
        }
    }

    private func setSchemaVersion(_ version: Int) throws {
        guard let db = db else { return }
        try db.run("PRAGMA user_version = \(version)")
    }

    private func migrateToV1() throws {
        guard let db = db else { return }

        // Create projects table
        try db.run(projectsTable.create(ifNotExists: true) { t in
            t.column(projectId, primaryKey: .autoincrement)
            t.column(projectName)
            t.column(projectDescription)
            t.column(projectColorHex, defaultValue: "#6B4C9A")
            t.column(projectIsArchived, defaultValue: false)
            t.column(projectCreatedAt, defaultValue: nil)
            t.column(projectUpdatedAt, defaultValue: nil)
        })

        // Create cards table with all columns
        try db.run(cardsTable.create(ifNotExists: true) { t in
            t.column(cardId, primaryKey: .autoincrement)
            t.column(cardProjectId)
            t.column(cardStage)
            t.column(cardTitle)
            t.column(cardData)
            t.column(cardSortOrder, defaultValue: 0)
            t.column(cardCreatedAt, defaultValue: nil)
            t.column(cardUpdatedAt, defaultValue: nil)
        })

        // Create default project
        let now = ISO8601DateFormatter().string(from: Date())
        let _ = try db.run(projectsTable.insert(
            projectName <- "My Roadmap",
            projectDescription <- "Default project",
            projectColorHex <- "#6B4C9A",
            projectIsArchived <- false,
            projectCreatedAt <- now,
            projectUpdatedAt <- now
        ))

        try setSchemaVersion(1)
    }

    private func migrateToV2() throws {
        guard let db = db else { return }

        // Check if project_id column exists
        let tableInfo = try db.prepare("PRAGMA table_info(cards)")
        var hasProjectId = false
        var hasSortOrder = false

        for row in tableInfo {
            if let name = row[1] as? String {
                if name == "project_id" { hasProjectId = true }
                if name == "sort_order" { hasSortOrder = true }
            }
        }

        // Add project_id column if missing
        if !hasProjectId {
            try db.run("ALTER TABLE cards ADD COLUMN project_id INTEGER")

            // Get default project id
            if let defaultProject = try db.pluck(projectsTable.select(projectId).limit(1)) {
                let defaultId = defaultProject[projectId]
                try db.run("UPDATE cards SET project_id = \(defaultId) WHERE project_id IS NULL")
            }
        }

        // Add sort_order column if missing
        if !hasSortOrder {
            try db.run("ALTER TABLE cards ADD COLUMN sort_order INTEGER DEFAULT 0")

            // Initialize sort orders by stage
            for stage in CardStage.allCases {
                let stageCards = try db.prepare(
                    cardsTable
                        .filter(cardStage == stage.rawValue)
                        .order(cardCreatedAt.asc)
                )

                var order = 0
                for row in stageCards {
                    let id = row[cardId]
                    try db.run(cardsTable.filter(cardId == id).update(cardSortOrder <- order))
                    order += 1
                }
            }
        }

        try setSchemaVersion(2)
    }

    private func migrateToV3() throws {
        guard let db = db else { return }

        // Check existing columns in projects table
        let tableInfo = try db.prepare("PRAGMA table_info(projects)")
        var hasOrganizationId = false
        var hasTeamId = false
        var hasSyncUUID = false

        for row in tableInfo {
            if let name = row[1] as? String {
                if name == "organization_id" { hasOrganizationId = true }
                if name == "team_id" { hasTeamId = true }
                if name == "sync_uuid" { hasSyncUUID = true }
            }
        }

        // Add organization_id column if missing
        if !hasOrganizationId {
            try db.run("ALTER TABLE projects ADD COLUMN organization_id TEXT")
        }

        // Add team_id column if missing
        if !hasTeamId {
            try db.run("ALTER TABLE projects ADD COLUMN team_id TEXT")
        }

        // Add sync_uuid column if missing
        if !hasSyncUUID {
            try db.run("ALTER TABLE projects ADD COLUMN sync_uuid TEXT")
        }

        try setSchemaVersion(3)
    }

    private func migrateToV4() throws {
        guard let db = db else { return }

        // Create objectives table
        try db.run("""
            CREATE TABLE IF NOT EXISTS objectives (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                project_id INTEGER NOT NULL,
                title TEXT NOT NULL,
                description TEXT,
                time_frame TEXT,
                start_date TEXT,
                end_date TEXT,
                status TEXT DEFAULT 'active',
                created_at TEXT,
                updated_at TEXT,
                FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE
            )
            """)

        // Create key_results table
        try db.run("""
            CREATE TABLE IF NOT EXISTS key_results (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                objective_id INTEGER NOT NULL,
                title TEXT NOT NULL,
                target_value REAL NOT NULL,
                current_value REAL DEFAULT 0,
                unit_of_measure TEXT,
                measurement_type TEXT DEFAULT 'increase',
                status TEXT DEFAULT 'on_track',
                created_at TEXT,
                updated_at TEXT,
                FOREIGN KEY (objective_id) REFERENCES objectives(id) ON DELETE CASCADE
            )
            """)

        // Create card_key_results junction table
        try db.run("""
            CREATE TABLE IF NOT EXISTS card_key_results (
                card_id INTEGER NOT NULL,
                key_result_id INTEGER NOT NULL,
                contribution_weight REAL DEFAULT 1.0,
                PRIMARY KEY (card_id, key_result_id),
                FOREIGN KEY (card_id) REFERENCES cards(id) ON DELETE CASCADE,
                FOREIGN KEY (key_result_id) REFERENCES key_results(id) ON DELETE CASCADE
            )
            """)

        // Create stage_criteria table
        try db.run("""
            CREATE TABLE IF NOT EXISTS stage_criteria (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                project_id INTEGER,
                from_stage TEXT NOT NULL,
                to_stage TEXT NOT NULL,
                criteria_title TEXT NOT NULL,
                criteria_description TEXT,
                is_required INTEGER DEFAULT 1,
                sort_order INTEGER DEFAULT 0,
                FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE
            )
            """)

        try setSchemaVersion(4)
    }

    private func migrateToV5() throws {
        guard let db = db else { return }

        // Create card_stage_history table for analytics
        try db.run("""
            CREATE TABLE IF NOT EXISTS card_stage_history (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                card_id INTEGER NOT NULL,
                from_stage TEXT,
                to_stage TEXT NOT NULL,
                changed_at TEXT NOT NULL,
                changed_by TEXT,
                notes TEXT,
                criteria_met TEXT,
                FOREIGN KEY (card_id) REFERENCES cards(id) ON DELETE CASCADE
            )
            """)

        // Create indexes for better query performance
        try db.run("CREATE INDEX IF NOT EXISTS idx_stage_history_card ON card_stage_history(card_id)")
        try db.run("CREATE INDEX IF NOT EXISTS idx_stage_history_date ON card_stage_history(changed_at)")

        // Create kr_progress_history table for tracking KR changes over time
        try db.run("""
            CREATE TABLE IF NOT EXISTS kr_progress_history (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                key_result_id INTEGER NOT NULL,
                value REAL NOT NULL,
                recorded_at TEXT NOT NULL,
                notes TEXT,
                FOREIGN KEY (key_result_id) REFERENCES key_results(id) ON DELETE CASCADE
            )
            """)

        try db.run("CREATE INDEX IF NOT EXISTS idx_kr_progress_kr ON kr_progress_history(key_result_id)")

        try setSchemaVersion(5)
    }

    private func migrateToV6() throws {
        guard let db = db else { return }

        // Create strategic_priorities table
        try db.run("""
            CREATE TABLE IF NOT EXISTS strategic_priorities (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                project_id INTEGER NOT NULL,
                name TEXT NOT NULL,
                description TEXT,
                color_hex TEXT NOT NULL DEFAULT '#6366F1',
                sort_order INTEGER DEFAULT 0,
                is_active INTEGER DEFAULT 1,
                created_at TEXT,
                updated_at TEXT,
                FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE
            )
            """)

        // Create card_priorities junction table
        try db.run("""
            CREATE TABLE IF NOT EXISTS card_priorities (
                card_id INTEGER NOT NULL,
                priority_id INTEGER NOT NULL,
                PRIMARY KEY (card_id, priority_id),
                FOREIGN KEY (card_id) REFERENCES cards(id) ON DELETE CASCADE,
                FOREIGN KEY (priority_id) REFERENCES strategic_priorities(id) ON DELETE CASCADE
            )
            """)

        try db.run("CREATE INDEX IF NOT EXISTS idx_priorities_project ON strategic_priorities(project_id)")
        try db.run("CREATE INDEX IF NOT EXISTS idx_card_priorities_card ON card_priorities(card_id)")
        try db.run("CREATE INDEX IF NOT EXISTS idx_card_priorities_priority ON card_priorities(priority_id)")

        try setSchemaVersion(6)
    }

    private func migrateToV7() throws {
        guard let db = db else { return }

        // Create local organizations table (for offline mode)
        try db.run("""
            CREATE TABLE IF NOT EXISTS local_organizations (
                id TEXT PRIMARY KEY,
                name TEXT NOT NULL,
                slug TEXT UNIQUE,
                description TEXT,
                logo_url TEXT,
                created_at TEXT,
                updated_at TEXT
            )
            """)

        // Create local teams table
        try db.run("""
            CREATE TABLE IF NOT EXISTS local_teams (
                id TEXT PRIMARY KEY,
                organization_id TEXT NOT NULL,
                name TEXT NOT NULL,
                description TEXT,
                created_at TEXT,
                updated_at TEXT,
                FOREIGN KEY (organization_id) REFERENCES local_organizations(id) ON DELETE CASCADE
            )
            """)

        // Create local organization members table
        try db.run("""
            CREATE TABLE IF NOT EXISTS local_organization_members (
                id TEXT PRIMARY KEY,
                organization_id TEXT NOT NULL,
                role TEXT NOT NULL DEFAULT 'owner',
                joined_at TEXT,
                FOREIGN KEY (organization_id) REFERENCES local_organizations(id) ON DELETE CASCADE
            )
            """)

        // Create local team members table
        try db.run("""
            CREATE TABLE IF NOT EXISTS local_team_members (
                id TEXT PRIMARY KEY,
                team_id TEXT NOT NULL,
                role TEXT NOT NULL DEFAULT 'product_owner',
                joined_at TEXT,
                FOREIGN KEY (team_id) REFERENCES local_teams(id) ON DELETE CASCADE
            )
            """)

        try db.run("CREATE INDEX IF NOT EXISTS idx_local_teams_org ON local_teams(organization_id)")
        try db.run("CREATE INDEX IF NOT EXISTS idx_local_org_members_org ON local_organization_members(organization_id)")
        try db.run("CREATE INDEX IF NOT EXISTS idx_local_team_members_team ON local_team_members(team_id)")

        try setSchemaVersion(7)
    }

    // MARK: - Project Operations

    func getAllProjects() throws -> [Project] {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        var projects: [Project] = []

        for row in try db.prepare(projectsTable.filter(projectIsArchived == false).order(projectCreatedAt.asc)) {
            projects.append(parseProject(from: row))
        }

        return projects
    }

    func createProject(_ project: Project) throws -> Project {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        let now = ISO8601DateFormatter().string(from: Date())

        let rowId = try db.run(projectsTable.insert(
            projectName <- project.name,
            projectDescription <- project.description,
            projectColorHex <- project.colorHex,
            projectIsArchived <- project.isArchived,
            projectCreatedAt <- now,
            projectUpdatedAt <- now,
            projectOrganizationId <- project.organizationId,
            projectTeamId <- project.teamId,
            projectSyncUUID <- project.syncUUID
        ))

        var newProject = project
        newProject.id = rowId
        newProject.createdAt = Date()
        newProject.updatedAt = Date()
        return newProject
    }

    func updateProject(_ project: Project) throws {
        guard let db = db, let id = project.id else {
            throw AppError.databaseError("Invalid project")
        }

        let now = ISO8601DateFormatter().string(from: Date())
        let row = projectsTable.filter(projectId == id)

        try db.run(row.update(
            projectName <- project.name,
            projectDescription <- project.description,
            projectColorHex <- project.colorHex,
            projectIsArchived <- project.isArchived,
            projectUpdatedAt <- now,
            projectOrganizationId <- project.organizationId,
            projectTeamId <- project.teamId,
            projectSyncUUID <- project.syncUUID
        ))
    }

    func deleteProject(_ project: Project) throws {
        guard let db = db, let id = project.id else {
            throw AppError.databaseError("Invalid project")
        }

        // Delete all cards in the project first
        try db.run(cardsTable.filter(cardProjectId == id).delete())

        // Delete the project
        try db.run(projectsTable.filter(projectId == id).delete())
    }

    func getDefaultProject() throws -> Project {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        if let row = try db.pluck(projectsTable.filter(projectIsArchived == false).order(projectCreatedAt.asc).limit(1)) {
            return parseProject(from: row)
        }

        // Create default if none exists
        return try createProject(Project.defaultProject)
    }

    private func parseProject(from row: Row) -> Project {
        let dateFormatter = ISO8601DateFormatter()

        // Try to read optional columns that may not exist in older schema versions (added in V3)
        let orgId = (try? row.get(projectOrganizationId)) ?? nil
        let teamIdValue = (try? row.get(projectTeamId)) ?? nil
        let syncUUIDValue = (try? row.get(projectSyncUUID)) ?? nil

        var project = Project(
            id: row[projectId],
            name: row[projectName],
            description: row[projectDescription],
            colorHex: row[projectColorHex],
            isArchived: row[projectIsArchived],
            organizationId: orgId,
            teamId: teamIdValue,
            syncUUID: syncUUIDValue
        )

        if let createdAtStr = row[projectCreatedAt] {
            project.createdAt = dateFormatter.date(from: createdAtStr)
        }
        if let updatedAtStr = row[projectUpdatedAt] {
            project.updatedAt = dateFormatter.date(from: updatedAtStr)
        }

        return project
    }

    // MARK: - Card Operations

    func getCards(forProject projectIdValue: Int64) throws -> [Card] {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        var cards: [Card] = []

        let query = cardsTable
            .filter(cardProjectId == projectIdValue)
            .order(cardSortOrder.asc, cardCreatedAt.asc)

        for row in try db.prepare(query) {
            if let card = parseCard(from: row) {
                cards.append(card)
            }
        }

        return cards
    }

    func getAllCards() -> [Card] {
        guard let db = db else { return [] }

        var cards: [Card] = []

        do {
            for row in try db.prepare(cardsTable.order(cardSortOrder.asc, cardCreatedAt.asc)) {
                if let card = parseCard(from: row) {
                    cards.append(card)
                }
            }
        } catch {
            print("Error fetching cards: \(error)")
        }

        return cards
    }

    func createCard(_ card: Card) throws -> Card {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        let encodedData = encodeCardData(card)
        let now = ISO8601DateFormatter().string(from: Date())

        // Get next sort order for the stage
        let maxOrder = try db.scalar(
            cardsTable
                .filter(cardProjectId == card.projectId && cardStage == card.stage.rawValue)
                .select(cardSortOrder.max)
        ) ?? -1

        let rowId = try db.run(cardsTable.insert(
            cardProjectId <- card.projectId,
            cardStage <- card.stage.rawValue,
            cardTitle <- card.title,
            cardData <- encodedData,
            cardSortOrder <- maxOrder + 1,
            cardCreatedAt <- now,
            cardUpdatedAt <- now
        ))

        var newCard = card
        newCard.id = rowId
        newCard.sortOrder = maxOrder + 1
        newCard.createdAt = Date()
        newCard.updatedAt = Date()
        return newCard
    }

    // Legacy method for backwards compatibility
    func createCard(_ card: Card) -> Card? {
        do {
            return try createCard(card) as Card
        } catch {
            print("Error creating card: \(error)")
            return nil
        }
    }

    func updateCard(_ card: Card) throws {
        guard let db = db, let id = card.id else {
            throw AppError.databaseError("Invalid card")
        }

        let encodedData = encodeCardData(card)
        let now = ISO8601DateFormatter().string(from: Date())
        let row = cardsTable.filter(cardId == id)

        try db.run(row.update(
            cardProjectId <- card.projectId,
            cardStage <- card.stage.rawValue,
            cardTitle <- card.title,
            cardData <- encodedData,
            cardSortOrder <- card.sortOrder,
            cardUpdatedAt <- now
        ))
    }

    // Legacy method
    func updateCard(_ card: Card) -> Bool {
        do {
            try updateCard(card) as Void
            return true
        } catch {
            print("Error updating card: \(error)")
            return false
        }
    }

    func deleteCard(_ card: Card) throws {
        guard let db = db, let id = card.id else {
            throw AppError.databaseError("Invalid card")
        }

        try db.run(cardsTable.filter(cardId == id).delete())
    }

    // Legacy method
    func deleteCard(_ card: Card) -> Bool {
        do {
            try deleteCard(card) as Void
            return true
        } catch {
            print("Error deleting card: \(error)")
            return false
        }
    }

    func updateCardSortOrders(_ cards: [Card]) throws {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        try db.transaction {
            for card in cards {
                if let id = card.id {
                    try db.run(cardsTable.filter(cardId == id).update(
                        cardSortOrder <- card.sortOrder
                    ))
                }
            }
        }
    }

    // MARK: - Import/Export

    func loadFromExistingDatabase(at path: String) -> [Card] {
        var cards: [Card] = []

        do {
            let importDb = try Connection(path)

            // Try to read from the import database
            let importTable = Table("cards")
            let importCreatedAt = Expression<String?>("created_at")

            for row in try importDb.prepare(importTable.order(importCreatedAt.desc)) {
                if let card = parseCard(from: row) {
                    cards.append(card)
                }
            }
        } catch {
            print("Error loading from database: \(error)")
        }

        return cards
    }

    func exportAllCards() -> String? {
        let cards = getAllCards()
        var exportData: [[String: Any]] = []

        for card in cards {
            var cardDict: [String: Any] = [
                "stage": card.stage.rawValue,
                "title": card.title,
                "sortOrder": card.sortOrder
            ]

            if let id = card.id { cardDict["id"] = id }
            if let projectId = card.projectId { cardDict["projectId"] = projectId }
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

    func importCards(from jsonString: String, toProject projectIdValue: Int64) throws -> [Card] {
        var importedCards: [Card] = []

        guard let jsonData = jsonString.data(using: .utf8),
              let cardsArray = try? JSONSerialization.jsonObject(with: jsonData) as? [[String: Any]] else {
            throw AppError.importError("Invalid JSON format")
        }

        for cardDict in cardsArray {
            guard let stageStr = cardDict["stage"] as? String,
                  let stage = CardStage(rawValue: stageStr),
                  let title = cardDict["title"] as? String else {
                continue
            }

            var card = Card(
                projectId: projectIdValue,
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

            let newCard = try createCard(card) as Card
            importedCards.append(newCard)
        }

        return importedCards
    }

    // Legacy method
    func importCards(from jsonString: String) -> [Card] {
        do {
            let defaultProject = try getDefaultProject()
            guard let projectId = defaultProject.id else { return [] }
            return try importCards(from: jsonString, toProject: projectId)
        } catch {
            print("Error importing cards: \(error)")
            return []
        }
    }

    // MARK: - Helpers

    private func parseCard(from row: Row) -> Card? {
        let stageValue = row[cardStage]
        guard let stage = CardStage(rawValue: stageValue) else { return nil }

        let dataJson = row[cardData]
        guard let jsonData = dataJson.data(using: .utf8),
              let dataDict = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] else {
            return nil
        }

        let dateFormatter = ISO8601DateFormatter()

        var card = Card(
            id: row[cardId],
            projectId: row[cardProjectId],
            stage: stage,
            title: dataDict["title"] as? String ?? row[cardTitle],
            ideaDescription: dataDict["ideaDescription"] as? String,
            ideaContext: dataDict["ideaContext"] as? String,
            problemDefinition: dataDict["problemDefinition"] as? String,
            valueExplanation: dataDict["valueExplanation"] as? String,
            successMetrics: dataDict["successMetrics"] as? String,
            possibleSolutions: dataDict["possibleSolutions"] as? String,
            solutionRequirements: dataDict["solutionRequirements"] as? String,
            compostReason: dataDict["compostReason"] as? String,
            lessonsLearned: dataDict["lessonsLearned"] as? String,
            sortOrder: row[cardSortOrder]
        )

        if let createdAtStr = row[cardCreatedAt] {
            card.createdAt = dateFormatter.date(from: createdAtStr)
        }
        if let updatedAtStr = row[cardUpdatedAt] {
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

    // MARK: - Objective CRUD

    func createObjective(_ objective: Objective) throws -> Objective {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        let now = ISO8601DateFormatter().string(from: Date())
        let dateFormatter = ISO8601DateFormatter()

        let descriptionValue: String? = objective.description
        let timeFrameValue: String? = objective.timeFrame
        let startDateValue: String? = objective.startDate.map { dateFormatter.string(from: $0) }
        let endDateValue: String? = objective.endDate.map { dateFormatter.string(from: $0) }

        let objectivesTable = Table("objectives")
        let objProjectId = Expression<Int64>("project_id")
        let objTitle = Expression<String>("title")
        let objDescription = Expression<String?>("description")
        let objTimeFrame = Expression<String?>("time_frame")
        let objStartDate = Expression<String?>("start_date")
        let objEndDate = Expression<String?>("end_date")
        let objStatus = Expression<String>("status")
        let objCreatedAt = Expression<String>("created_at")
        let objUpdatedAt = Expression<String>("updated_at")

        let rowId = try db.run(objectivesTable.insert(
            objProjectId <- objective.projectId,
            objTitle <- objective.title,
            objDescription <- descriptionValue,
            objTimeFrame <- timeFrameValue,
            objStartDate <- startDateValue,
            objEndDate <- endDateValue,
            objStatus <- objective.status.rawValue,
            objCreatedAt <- now,
            objUpdatedAt <- now
        ))

        var newObjective = objective
        newObjective.id = rowId
        newObjective.createdAt = Date()
        newObjective.updatedAt = Date()
        return newObjective
    }

    func getObjectives(forProject projectIdValue: Int64) throws -> [Objective] {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        var objectives: [Objective] = []
        let dateFormatter = ISO8601DateFormatter()

        for row in try db.prepare(
            "SELECT id, project_id, title, description, time_frame, start_date, end_date, status, created_at, updated_at FROM objectives WHERE project_id = ? ORDER BY created_at DESC",
            projectIdValue
        ) {
            var objective = Objective(
                id: row[0] as? Int64,
                projectId: row[1] as! Int64,
                title: row[2] as! String,
                description: row[3] as? String,
                timeFrame: row[4] as? String,
                status: ObjectiveStatus(rawValue: row[7] as? String ?? "active") ?? .active
            )

            if let startDateStr = row[5] as? String {
                objective.startDate = dateFormatter.date(from: startDateStr)
            }
            if let endDateStr = row[6] as? String {
                objective.endDate = dateFormatter.date(from: endDateStr)
            }
            if let createdAtStr = row[8] as? String {
                objective.createdAt = dateFormatter.date(from: createdAtStr)
            }
            if let updatedAtStr = row[9] as? String {
                objective.updatedAt = dateFormatter.date(from: updatedAtStr)
            }

            // Load key results
            objective.keyResults = try getKeyResults(forObjective: objective.id!)

            objectives.append(objective)
        }

        return objectives
    }

    func updateObjective(_ objective: Objective) throws {
        guard let db = db, let objId = objective.id else {
            throw AppError.databaseError("Invalid objective")
        }

        let now = ISO8601DateFormatter().string(from: Date())
        let dateFormatter = ISO8601DateFormatter()

        let descriptionValue: String? = objective.description
        let timeFrameValue: String? = objective.timeFrame
        let startDateValue: String? = objective.startDate.map { dateFormatter.string(from: $0) }
        let endDateValue: String? = objective.endDate.map { dateFormatter.string(from: $0) }

        let objectivesTable = Table("objectives")
        let objIdCol = Expression<Int64>("id")
        let objTitle = Expression<String>("title")
        let objDescription = Expression<String?>("description")
        let objTimeFrame = Expression<String?>("time_frame")
        let objStartDate = Expression<String?>("start_date")
        let objEndDate = Expression<String?>("end_date")
        let objStatus = Expression<String>("status")
        let objUpdatedAt = Expression<String>("updated_at")

        try db.run(objectivesTable.filter(objIdCol == objId).update(
            objTitle <- objective.title,
            objDescription <- descriptionValue,
            objTimeFrame <- timeFrameValue,
            objStartDate <- startDateValue,
            objEndDate <- endDateValue,
            objStatus <- objective.status.rawValue,
            objUpdatedAt <- now
        ))
    }

    func deleteObjective(_ objective: Objective) throws {
        guard let db = db, let objId = objective.id else {
            throw AppError.databaseError("Invalid objective")
        }

        let objectivesTable = Table("objectives")
        let objIdCol = Expression<Int64>("id")
        try db.run(objectivesTable.filter(objIdCol == objId).delete())
    }

    // MARK: - Key Result CRUD

    func createKeyResult(_ keyResult: KeyResult) throws -> KeyResult {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        let now = ISO8601DateFormatter().string(from: Date())
        let unitValue: String? = keyResult.unitOfMeasure

        let krTable = Table("key_results")
        let krObjectiveId = Expression<Int64>("objective_id")
        let krTitle = Expression<String>("title")
        let krTargetValue = Expression<Double>("target_value")
        let krCurrentValue = Expression<Double>("current_value")
        let krUnitOfMeasure = Expression<String?>("unit_of_measure")
        let krMeasurementType = Expression<String>("measurement_type")
        let krStatus = Expression<String>("status")
        let krCreatedAt = Expression<String>("created_at")
        let krUpdatedAt = Expression<String>("updated_at")

        let rowId = try db.run(krTable.insert(
            krObjectiveId <- keyResult.objectiveId,
            krTitle <- keyResult.title,
            krTargetValue <- keyResult.targetValue,
            krCurrentValue <- keyResult.currentValue,
            krUnitOfMeasure <- unitValue,
            krMeasurementType <- keyResult.measurementType.rawValue,
            krStatus <- keyResult.status.rawValue,
            krCreatedAt <- now,
            krUpdatedAt <- now
        ))

        var newKeyResult = keyResult
        newKeyResult.id = rowId
        newKeyResult.createdAt = Date()
        newKeyResult.updatedAt = Date()
        return newKeyResult
    }

    func getKeyResults(forObjective objectiveId: Int64) throws -> [KeyResult] {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        var keyResults: [KeyResult] = []
        let dateFormatter = ISO8601DateFormatter()

        for row in try db.prepare(
            "SELECT id, objective_id, title, target_value, current_value, unit_of_measure, measurement_type, status, created_at, updated_at FROM key_results WHERE objective_id = ? ORDER BY created_at ASC",
            objectiveId
        ) {
            var kr = KeyResult(
                id: row[0] as? Int64,
                objectiveId: row[1] as! Int64,
                title: row[2] as! String,
                targetValue: row[3] as! Double,
                currentValue: row[4] as! Double,
                unitOfMeasure: row[5] as? String,
                measurementType: MeasurementType(rawValue: row[6] as? String ?? "increase") ?? .increase,
                status: KeyResultStatus(rawValue: row[7] as? String ?? "on_track") ?? .onTrack
            )

            if let createdAtStr = row[8] as? String {
                kr.createdAt = dateFormatter.date(from: createdAtStr)
            }
            if let updatedAtStr = row[9] as? String {
                kr.updatedAt = dateFormatter.date(from: updatedAtStr)
            }

            keyResults.append(kr)
        }

        return keyResults
    }

    func updateKeyResult(_ keyResult: KeyResult) throws {
        guard let db = db, let krId = keyResult.id else {
            throw AppError.databaseError("Invalid key result")
        }

        let now = ISO8601DateFormatter().string(from: Date())
        let unitValue: String? = keyResult.unitOfMeasure

        let krTable = Table("key_results")
        let krIdCol = Expression<Int64>("id")
        let krTitle = Expression<String>("title")
        let krTargetValue = Expression<Double>("target_value")
        let krCurrentValue = Expression<Double>("current_value")
        let krUnitOfMeasure = Expression<String?>("unit_of_measure")
        let krMeasurementType = Expression<String>("measurement_type")
        let krStatus = Expression<String>("status")
        let krUpdatedAt = Expression<String>("updated_at")

        try db.run(krTable.filter(krIdCol == krId).update(
            krTitle <- keyResult.title,
            krTargetValue <- keyResult.targetValue,
            krCurrentValue <- keyResult.currentValue,
            krUnitOfMeasure <- unitValue,
            krMeasurementType <- keyResult.measurementType.rawValue,
            krStatus <- keyResult.status.rawValue,
            krUpdatedAt <- now
        ))
    }

    func deleteKeyResult(_ keyResult: KeyResult) throws {
        guard let db = db, let id = keyResult.id else {
            throw AppError.databaseError("Invalid key result")
        }

        try db.run("DELETE FROM key_results WHERE id = ?", id)
    }

    // MARK: - Card-KR Links

    func linkCardToKeyResult(cardId: Int64, keyResultId: Int64, weight: Double = 1.0) throws {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        try db.run(
            "INSERT OR REPLACE INTO card_key_results (card_id, key_result_id, contribution_weight) VALUES (?, ?, ?)",
            cardId, keyResultId, weight
        )
    }

    func unlinkCardFromKeyResult(cardId: Int64, keyResultId: Int64) throws {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        try db.run("DELETE FROM card_key_results WHERE card_id = ? AND key_result_id = ?", cardId, keyResultId)
    }

    func getLinkedKeyResults(forCard cardId: Int64) throws -> [KeyResult] {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        var keyResults: [KeyResult] = []
        let dateFormatter = ISO8601DateFormatter()

        for row in try db.prepare("""
            SELECT kr.id, kr.objective_id, kr.title, kr.target_value, kr.current_value, kr.unit_of_measure, kr.measurement_type, kr.status, kr.created_at, kr.updated_at
            FROM key_results kr
            JOIN card_key_results ckr ON kr.id = ckr.key_result_id
            WHERE ckr.card_id = ?
            """, cardId) {
            var kr = KeyResult(
                id: row[0] as? Int64,
                objectiveId: row[1] as! Int64,
                title: row[2] as! String,
                targetValue: row[3] as! Double,
                currentValue: row[4] as! Double,
                unitOfMeasure: row[5] as? String,
                measurementType: MeasurementType(rawValue: row[6] as? String ?? "increase") ?? .increase,
                status: KeyResultStatus(rawValue: row[7] as? String ?? "on_track") ?? .onTrack
            )

            if let createdAtStr = row[8] as? String {
                kr.createdAt = dateFormatter.date(from: createdAtStr)
            }
            if let updatedAtStr = row[9] as? String {
                kr.updatedAt = dateFormatter.date(from: updatedAtStr)
            }

            keyResults.append(kr)
        }

        return keyResults
    }

    // MARK: - Stage Criteria

    func getStageCriteria(projectId: Int64?, from: CardStage, to: CardStage) throws -> [StageCriteria] {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        var criteria: [StageCriteria] = []

        let query: String
        if projectId == nil {
            query = "SELECT id, project_id, from_stage, to_stage, criteria_title, criteria_description, is_required, sort_order FROM stage_criteria WHERE project_id IS NULL AND from_stage = ? AND to_stage = ? ORDER BY sort_order"
        } else {
            query = "SELECT id, project_id, from_stage, to_stage, criteria_title, criteria_description, is_required, sort_order FROM stage_criteria WHERE (project_id IS NULL OR project_id = ?) AND from_stage = ? AND to_stage = ? ORDER BY sort_order"
        }

        let stmt: Statement
        if let pid = projectId {
            stmt = try db.prepare(query, pid, from.rawValue, to.rawValue)
        } else {
            stmt = try db.prepare(query, from.rawValue, to.rawValue)
        }

        for row in stmt {
            let sc = StageCriteria(
                id: row[0] as? Int64,
                projectId: row[1] as? Int64,
                fromStage: CardStage(rawValue: row[2] as! String) ?? from,
                toStage: CardStage(rawValue: row[3] as! String) ?? to,
                criteriaTitle: row[4] as! String,
                criteriaDescription: row[5] as? String,
                isRequired: (row[6] as? Int64 ?? 1) == 1,
                sortOrder: Int(row[7] as? Int64 ?? 0)
            )
            criteria.append(sc)
        }

        // If no custom criteria, return defaults
        if criteria.isEmpty {
            return StageCriteria.criteriaFor(from: from, to: to)
        }

        return criteria
    }

    func saveStageCriteria(_ criteria: [StageCriteria], forProject projectId: Int64?) throws {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        let scTable = Table("stage_criteria")
        let scProjectId = Expression<Int64?>("project_id")
        let scFromStage = Expression<String>("from_stage")
        let scToStage = Expression<String>("to_stage")
        let scCriteriaTitle = Expression<String>("criteria_title")
        let scCriteriaDescription = Expression<String?>("criteria_description")
        let scIsRequired = Expression<Int>("is_required")
        let scSortOrder = Expression<Int>("sort_order")

        // Delete existing criteria for this project/transition
        if let first = criteria.first {
            var query = scTable.filter(scFromStage == first.fromStage.rawValue && scToStage == first.toStage.rawValue)
            if let pid = projectId {
                query = query.filter(scProjectId == pid)
            } else {
                query = query.filter(scProjectId == nil)
            }
            try db.run(query.delete())
        }

        // Insert new criteria
        for sc in criteria {
            try db.run(scTable.insert(
                scProjectId <- projectId,
                scFromStage <- sc.fromStage.rawValue,
                scToStage <- sc.toStage.rawValue,
                scCriteriaTitle <- sc.criteriaTitle,
                scCriteriaDescription <- sc.criteriaDescription,
                scIsRequired <- (sc.isRequired ? 1 : 0),
                scSortOrder <- sc.sortOrder
            ))
        }
    }

    // MARK: - Strategic Priorities CRUD

    func createStrategicPriority(_ priority: StrategicPriority) throws -> StrategicPriority {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        let now = ISO8601DateFormatter().string(from: Date())

        let prioritiesTable = Table("strategic_priorities")
        let pProjectId = Expression<Int64>("project_id")
        let pName = Expression<String>("name")
        let pDescription = Expression<String?>("description")
        let pColorHex = Expression<String>("color_hex")
        let pSortOrder = Expression<Int>("sort_order")
        let pIsActive = Expression<Int>("is_active")
        let pCreatedAt = Expression<String>("created_at")
        let pUpdatedAt = Expression<String>("updated_at")

        let rowId = try db.run(prioritiesTable.insert(
            pProjectId <- priority.projectId,
            pName <- priority.name,
            pDescription <- priority.description,
            pColorHex <- priority.colorHex,
            pSortOrder <- priority.sortOrder,
            pIsActive <- (priority.isActive ? 1 : 0),
            pCreatedAt <- now,
            pUpdatedAt <- now
        ))

        var newPriority = priority
        newPriority.id = rowId
        newPriority.createdAt = Date()
        newPriority.updatedAt = Date()
        return newPriority
    }

    func getStrategicPriorities(forProject projectId: Int64) throws -> [StrategicPriority] {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        var priorities: [StrategicPriority] = []
        let dateFormatter = ISO8601DateFormatter()

        for row in try db.prepare(
            "SELECT id, project_id, name, description, color_hex, sort_order, is_active, created_at, updated_at FROM strategic_priorities WHERE project_id = ? ORDER BY sort_order ASC",
            projectId
        ) {
            var priority = StrategicPriority(
                id: row[0] as? Int64,
                projectId: row[1] as! Int64,
                name: row[2] as! String,
                description: row[3] as? String,
                colorHex: row[4] as? String ?? "#6366F1",
                sortOrder: Int(row[5] as? Int64 ?? 0),
                isActive: (row[6] as? Int64 ?? 1) == 1
            )

            if let createdAtStr = row[7] as? String {
                priority.createdAt = dateFormatter.date(from: createdAtStr)
            }
            if let updatedAtStr = row[8] as? String {
                priority.updatedAt = dateFormatter.date(from: updatedAtStr)
            }

            priorities.append(priority)
        }

        return priorities
    }

    func updateStrategicPriority(_ priority: StrategicPriority) throws {
        guard let db = db, let priorityId = priority.id else {
            throw AppError.databaseError("Invalid priority")
        }

        let now = ISO8601DateFormatter().string(from: Date())

        let prioritiesTable = Table("strategic_priorities")
        let pId = Expression<Int64>("id")
        let pName = Expression<String>("name")
        let pDescription = Expression<String?>("description")
        let pColorHex = Expression<String>("color_hex")
        let pSortOrder = Expression<Int>("sort_order")
        let pIsActive = Expression<Int>("is_active")
        let pUpdatedAt = Expression<String>("updated_at")

        try db.run(prioritiesTable.filter(pId == priorityId).update(
            pName <- priority.name,
            pDescription <- priority.description,
            pColorHex <- priority.colorHex,
            pSortOrder <- priority.sortOrder,
            pIsActive <- (priority.isActive ? 1 : 0),
            pUpdatedAt <- now
        ))
    }

    func deleteStrategicPriority(_ priority: StrategicPriority) throws {
        guard let db = db, let priorityId = priority.id else {
            throw AppError.databaseError("Invalid priority")
        }

        let prioritiesTable = Table("strategic_priorities")
        let pId = Expression<Int64>("id")
        try db.run(prioritiesTable.filter(pId == priorityId).delete())
    }

    // MARK: - Card-Priority Links

    func linkCardToPriority(cardId: Int64, priorityId: Int64) throws {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        try db.run(
            "INSERT OR REPLACE INTO card_priorities (card_id, priority_id) VALUES (?, ?)",
            cardId, priorityId
        )
    }

    func unlinkCardFromPriority(cardId: Int64, priorityId: Int64) throws {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        try db.run("DELETE FROM card_priorities WHERE card_id = ? AND priority_id = ?", cardId, priorityId)
    }

    func getLinkedPriorities(forCard cardId: Int64) throws -> [StrategicPriority] {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        var priorities: [StrategicPriority] = []
        let dateFormatter = ISO8601DateFormatter()

        for row in try db.prepare("""
            SELECT sp.id, sp.project_id, sp.name, sp.description, sp.color_hex, sp.sort_order, sp.is_active, sp.created_at, sp.updated_at
            FROM strategic_priorities sp
            JOIN card_priorities cp ON sp.id = cp.priority_id
            WHERE cp.card_id = ?
            """, cardId) {
            var priority = StrategicPriority(
                id: row[0] as? Int64,
                projectId: row[1] as! Int64,
                name: row[2] as! String,
                description: row[3] as? String,
                colorHex: row[4] as? String ?? "#6366F1",
                sortOrder: Int(row[5] as? Int64 ?? 0),
                isActive: (row[6] as? Int64 ?? 1) == 1
            )

            if let createdAtStr = row[7] as? String {
                priority.createdAt = dateFormatter.date(from: createdAtStr)
            }
            if let updatedAtStr = row[8] as? String {
                priority.updatedAt = dateFormatter.date(from: updatedAtStr)
            }

            priorities.append(priority)
        }

        return priorities
    }

    func getCardsLinkedToPriority(priorityId: Int64) throws -> [Card] {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        // First get card IDs linked to this priority
        var cardIds: [Int64] = []
        for row in try db.prepare("SELECT card_id FROM card_priorities WHERE priority_id = ?", priorityId) {
            if let cardIdValue = row[0] as? Int64 {
                cardIds.append(cardIdValue)
            }
        }

        // Then fetch the cards
        var cards: [Card] = []
        for cardIdValue in cardIds {
            let query = cardsTable.filter(cardId == cardIdValue)
            for row in try db.prepare(query) {
                if let card = parseCard(from: row) {
                    cards.append(card)
                }
            }
        }

        return cards
    }

    // MARK: - Local Organization Operations (Offline Mode)

    func getLocalOrganizations() throws -> [Organization] {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        var organizations: [Organization] = []
        let dateFormatter = ISO8601DateFormatter()

        for row in try db.prepare("SELECT id, name, slug, description, logo_url, created_at, updated_at FROM local_organizations ORDER BY created_at ASC") {
            let org = Organization(
                id: UUID(uuidString: row[0] as! String),
                name: row[1] as! String,
                slug: row[2] as? String,
                description: row[3] as? String,
                logoURL: row[4] as? String,
                createdBy: nil,
                createdAt: (row[5] as? String).flatMap { dateFormatter.date(from: $0) },
                updatedAt: (row[6] as? String).flatMap { dateFormatter.date(from: $0) }
            )
            organizations.append(org)
        }

        return organizations
    }

    func createLocalOrganization(_ org: Organization) throws -> Organization {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        let dateFormatter = ISO8601DateFormatter()
        let now = dateFormatter.string(from: Date())
        let orgId = org.id ?? UUID()

        try db.run("""
            INSERT INTO local_organizations (id, name, slug, description, logo_url, created_at, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?)
            """,
            orgId.uuidString,
            org.name,
            org.slug ?? Organization.generateSlug(from: org.name),
            org.description,
            org.logoURL,
            now,
            now
        )

        // Add creator as owner
        let memberId = UUID()
        try db.run("""
            INSERT INTO local_organization_members (id, organization_id, role, joined_at)
            VALUES (?, ?, ?, ?)
            """,
            memberId.uuidString,
            orgId.uuidString,
            "owner",
            now
        )

        var created = org
        created.id = orgId
        created.createdAt = Date()
        created.updatedAt = Date()
        return created
    }

    func updateLocalOrganization(_ org: Organization) throws {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        guard let orgId = org.id else {
            throw AppError.databaseError("Organization ID is required")
        }

        let dateFormatter = ISO8601DateFormatter()
        let now = dateFormatter.string(from: Date())

        try db.run("""
            UPDATE local_organizations SET name = ?, slug = ?, description = ?, logo_url = ?, updated_at = ?
            WHERE id = ?
            """,
            org.name,
            org.slug,
            org.description,
            org.logoURL,
            now,
            orgId.uuidString
        )
    }

    func deleteLocalOrganization(_ orgId: UUID) throws {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        try db.run("DELETE FROM local_organizations WHERE id = ?", orgId.uuidString)
    }

    // MARK: - Local Team Operations (Offline Mode)

    func getLocalTeams(forOrganization orgId: UUID) throws -> [Team] {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        var teams: [Team] = []
        let dateFormatter = ISO8601DateFormatter()

        for row in try db.prepare("SELECT id, organization_id, name, description, created_at, updated_at FROM local_teams WHERE organization_id = ? ORDER BY created_at ASC", orgId.uuidString) {
            let team = Team(
                id: UUID(uuidString: row[0] as! String),
                organizationId: UUID(uuidString: row[1] as! String) ?? orgId,
                name: row[2] as! String,
                description: row[3] as? String,
                createdBy: nil,
                createdAt: (row[4] as? String).flatMap { dateFormatter.date(from: $0) },
                updatedAt: (row[5] as? String).flatMap { dateFormatter.date(from: $0) }
            )
            teams.append(team)
        }

        return teams
    }

    func createLocalTeam(_ team: Team) throws -> Team {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        let dateFormatter = ISO8601DateFormatter()
        let now = dateFormatter.string(from: Date())
        let teamId = team.id ?? UUID()

        try db.run("""
            INSERT INTO local_teams (id, organization_id, name, description, created_at, updated_at)
            VALUES (?, ?, ?, ?, ?, ?)
            """,
            teamId.uuidString,
            team.organizationId.uuidString,
            team.name,
            team.description,
            now,
            now
        )

        // Add creator as product owner
        let memberId = UUID()
        try db.run("""
            INSERT INTO local_team_members (id, team_id, role, joined_at)
            VALUES (?, ?, ?, ?)
            """,
            memberId.uuidString,
            teamId.uuidString,
            "product_owner",
            now
        )

        var created = team
        created.id = teamId
        created.createdAt = Date()
        created.updatedAt = Date()
        return created
    }

    func updateLocalTeam(_ team: Team) throws {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        guard let teamId = team.id else {
            throw AppError.databaseError("Team ID is required")
        }

        let dateFormatter = ISO8601DateFormatter()
        let now = dateFormatter.string(from: Date())

        try db.run("""
            UPDATE local_teams SET name = ?, description = ?, updated_at = ?
            WHERE id = ?
            """,
            team.name,
            team.description,
            now,
            teamId.uuidString
        )
    }

    func deleteLocalTeam(_ teamId: UUID) throws {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        try db.run("DELETE FROM local_teams WHERE id = ?", teamId.uuidString)
    }
}
