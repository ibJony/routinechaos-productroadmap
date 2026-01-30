import Foundation
import SQLite

class AnalyticsService {
    static let shared = AnalyticsService()

    private var db: Connection? { DatabaseService.shared.getDatabase() }

    private init() {}

    // MARK: - Record Stage Change

    func recordStageChange(cardId: Int64, from: CardStage?, to: CardStage, changedBy: String? = nil, notes: String? = nil) throws {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        let now = ISO8601DateFormatter().string(from: Date())

        let historyTable = Table("card_stage_history")
        let colCardId = Expression<Int64>("card_id")
        let colFromStage = Expression<String?>("from_stage")
        let colToStage = Expression<String>("to_stage")
        let colChangedAt = Expression<String>("changed_at")
        let colChangedBy = Expression<String?>("changed_by")
        let colNotes = Expression<String?>("notes")

        try db.run(historyTable.insert(
            colCardId <- cardId,
            colFromStage <- from?.rawValue,
            colToStage <- to.rawValue,
            colChangedAt <- now,
            colChangedBy <- changedBy,
            colNotes <- notes
        ))
    }

    // MARK: - Get Stage History

    func getStageHistory(forCard cardId: Int64) throws -> [StageChangeRecord] {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        var records: [StageChangeRecord] = []
        let dateFormatter = ISO8601DateFormatter()

        for row in try db.prepare(
            "SELECT id, card_id, from_stage, to_stage, changed_at, changed_by, notes FROM card_stage_history WHERE card_id = ? ORDER BY changed_at DESC",
            cardId
        ) {
            let record = StageChangeRecord(
                id: row[0] as? Int64,
                cardId: row[1] as! Int64,
                fromStage: (row[2] as? String).flatMap { CardStage(rawValue: $0) },
                toStage: CardStage(rawValue: row[3] as! String) ?? .ideas,
                changedAt: dateFormatter.date(from: row[4] as! String) ?? Date(),
                changedBy: row[5] as? String,
                notes: row[6] as? String
            )
            records.append(record)
        }

        return records
    }

    func getStageHistory(forProject projectId: Int64?, since: Date) throws -> [StageChangeRecord] {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        var records: [StageChangeRecord] = []
        let dateFormatter = ISO8601DateFormatter()
        let sinceStr = dateFormatter.string(from: since)

        let stmt: Statement
        if let projectId = projectId {
            stmt = try db.prepare("""
                SELECT h.id, h.card_id, h.from_stage, h.to_stage, h.changed_at, h.changed_by, h.notes
                FROM card_stage_history h
                JOIN cards c ON h.card_id = c.id
                WHERE c.project_id = ? AND h.changed_at >= ?
                ORDER BY h.changed_at DESC
            """, projectId, sinceStr)
        } else {
            stmt = try db.prepare(
                "SELECT id, card_id, from_stage, to_stage, changed_at, changed_by, notes FROM card_stage_history WHERE changed_at >= ? ORDER BY changed_at DESC",
                sinceStr
            )
        }

        for row in stmt {
            let record = StageChangeRecord(
                id: row[0] as? Int64,
                cardId: row[1] as! Int64,
                fromStage: (row[2] as? String).flatMap { CardStage(rawValue: $0) },
                toStage: CardStage(rawValue: row[3] as! String) ?? .ideas,
                changedAt: dateFormatter.date(from: row[4] as! String) ?? Date(),
                changedBy: row[5] as? String,
                notes: row[6] as? String
            )
            records.append(record)
        }

        return records
    }

    // MARK: - Dashboard Metrics

    func getDashboardMetrics(projectId: Int64?, period: TimePeriod) throws -> DashboardMetrics {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        var metrics = DashboardMetrics(period: period)
        let dateFormatter = ISO8601DateFormatter()
        let startStr = dateFormatter.string(from: metrics.startDate)

        // Get card counts by stage
        let stageStmt: Statement
        if let projectId = projectId {
            stageStmt = try db.prepare("SELECT stage, COUNT(*) FROM cards WHERE project_id = ? GROUP BY stage", projectId)
        } else {
            stageStmt = try db.prepare("SELECT stage, COUNT(*) FROM cards GROUP BY stage")
        }

        for row in stageStmt {
            let stage = CardStage(rawValue: row[0] as! String) ?? .ideas
            let count = Int(row[1] as! Int64)

            switch stage {
            case .ideas: metrics.ideasCount = count
            case .exploration: metrics.explorationCount = count
            case .prototyping: metrics.prototypingCount = count
            case .production: metrics.productionCount = count
            case .compost: metrics.compostCount = count
            }
        }

        metrics.totalInitiatives = metrics.explorationCount + metrics.prototypingCount + metrics.productionCount
        metrics.initiativesShipped = metrics.productionCount
        metrics.initiativesInProgress = metrics.explorationCount + metrics.prototypingCount
        metrics.initiativesComposted = metrics.compostCount

        // Get cards created this period
        let createdStmt: Statement
        if let projectId = projectId {
            createdStmt = try db.prepare("SELECT COUNT(*) FROM cards WHERE project_id = ? AND created_at >= ?", projectId, startStr)
        } else {
            createdStmt = try db.prepare("SELECT COUNT(*) FROM cards WHERE created_at >= ?", startStr)
        }

        if let row = createdStmt.makeIterator().next() {
            metrics.cardsCreatedThisPeriod = Int(row[0] as! Int64)
        }

        // Get stage transitions this period (only if table exists)
        do {
            let transitionStmt: Statement
            if let projectId = projectId {
                transitionStmt = try db.prepare("""
                    SELECT COUNT(*) FROM card_stage_history h
                    JOIN cards c ON h.card_id = c.id
                    WHERE c.project_id = ? AND h.changed_at >= ?
                """, projectId, startStr)
            } else {
                transitionStmt = try db.prepare("SELECT COUNT(*) FROM card_stage_history WHERE changed_at >= ?", startStr)
            }

            if let row = transitionStmt.makeIterator().next() {
                metrics.cardsMovedThisPeriod = Int(row[0] as! Int64)
            }
        } catch {
            // Table might not exist yet, ignore
        }

        // Get OKR metrics (only if table exists)
        do {
            let okrStmt: Statement
            if let projectId = projectId {
                okrStmt = try db.prepare("SELECT status, COUNT(*) FROM objectives WHERE project_id = ? GROUP BY status", projectId)
            } else {
                okrStmt = try db.prepare("SELECT status, COUNT(*) FROM objectives GROUP BY status")
            }

            for row in okrStmt {
                let status = ObjectiveStatus(rawValue: row[0] as! String) ?? .active
                let count = Int(row[1] as! Int64)
                metrics.totalObjectives += count
                if status == .achieved {
                    metrics.objectivesAchieved += count
                }
            }
        } catch {
            // Table might not exist yet, ignore
        }

        // Get KR metrics (only if table exists)
        do {
            let krStmt: Statement
            if let projectId = projectId {
                krStmt = try db.prepare("""
                    SELECT kr.status, COUNT(*), AVG(CASE WHEN kr.target_value > 0 THEN (kr.current_value / kr.target_value) * 100 ELSE 0 END)
                    FROM key_results kr
                    JOIN objectives o ON kr.objective_id = o.id
                    WHERE o.project_id = ?
                    GROUP BY kr.status
                """, projectId)
            } else {
                krStmt = try db.prepare("""
                    SELECT status, COUNT(*), AVG(CASE WHEN target_value > 0 THEN (current_value / target_value) * 100 ELSE 0 END)
                    FROM key_results
                    GROUP BY status
                """)
            }

            var totalProgress = 0.0
            var krCount = 0

            for row in krStmt {
                let status = KeyResultStatus(rawValue: row[0] as! String) ?? .onTrack
                let count = Int(row[1] as! Int64)
                let avgProgress = row[2] as? Double ?? 0

                metrics.keyResultsTotal += count
                if status == .achieved {
                    metrics.keyResultsAchieved += count
                }
                totalProgress += avgProgress * Double(count)
                krCount += count
            }

            if krCount > 0 {
                metrics.averageKRProgress = totalProgress / Double(krCount)
            }
        } catch {
            // Table might not exist yet, ignore
        }

        // Calculate stage transitions summary
        do {
            metrics.stageTransitions = try getStageTransitionSummary(projectId: projectId, since: metrics.startDate)
        } catch {
            // Ignore errors
        }

        // Get Strategic Priority metrics
        do {
            metrics.priorityDistribution = try getPriorityDistribution(projectId: projectId)
            metrics.totalPriorities = metrics.priorityDistribution.count

            // Count cards with/without priorities
            let totalCardsWithPriorities = metrics.priorityDistribution.reduce(0) { $0 + $1.cardCount }
            metrics.cardsWithPriority = totalCardsWithPriorities
            metrics.cardsWithoutPriority = metrics.totalInitiatives + metrics.ideasCount - totalCardsWithPriorities
            if metrics.cardsWithoutPriority < 0 { metrics.cardsWithoutPriority = 0 }
        } catch {
            // Ignore errors - table might not exist
        }

        return metrics
    }

    // MARK: - Priority Distribution

    private func getPriorityDistribution(projectId: Int64?) throws -> [PriorityMetric] {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        var priorities: [PriorityMetric] = []

        // Get all priorities for the project
        let priorityStmt: Statement
        if let projectId = projectId {
            priorityStmt = try db.prepare("""
                SELECT sp.id, sp.name, sp.color_hex,
                       COUNT(cp.card_id) as total_cards,
                       SUM(CASE WHEN c.stage IN ('exploration', 'prototyping') THEN 1 ELSE 0 END) as in_progress,
                       SUM(CASE WHEN c.stage = 'production' THEN 1 ELSE 0 END) as shipped,
                       SUM(CASE WHEN c.stage = 'compost' THEN 1 ELSE 0 END) as composted
                FROM strategic_priorities sp
                LEFT JOIN card_priorities cp ON sp.id = cp.priority_id
                LEFT JOIN cards c ON cp.card_id = c.id
                WHERE sp.project_id = ? AND sp.is_active = 1
                GROUP BY sp.id, sp.name, sp.color_hex
                ORDER BY total_cards DESC
            """, projectId)
        } else {
            priorityStmt = try db.prepare("""
                SELECT sp.id, sp.name, sp.color_hex,
                       COUNT(cp.card_id) as total_cards,
                       SUM(CASE WHEN c.stage IN ('exploration', 'prototyping') THEN 1 ELSE 0 END) as in_progress,
                       SUM(CASE WHEN c.stage = 'production' THEN 1 ELSE 0 END) as shipped,
                       SUM(CASE WHEN c.stage = 'compost' THEN 1 ELSE 0 END) as composted
                FROM strategic_priorities sp
                LEFT JOIN card_priorities cp ON sp.id = cp.priority_id
                LEFT JOIN cards c ON cp.card_id = c.id
                WHERE sp.is_active = 1
                GROUP BY sp.id, sp.name, sp.color_hex
                ORDER BY total_cards DESC
            """)
        }

        for row in priorityStmt {
            let metric = PriorityMetric(
                id: row[0] as! Int64,
                name: row[1] as! String,
                colorHex: row[2] as! String,
                cardCount: Int(row[3] as? Int64 ?? 0),
                inProgressCount: Int(row[4] as? Int64 ?? 0),
                shippedCount: Int(row[5] as? Int64 ?? 0),
                compostedCount: Int(row[6] as? Int64 ?? 0)
            )
            priorities.append(metric)
        }

        return priorities
    }

    // MARK: - Stage Transition Summary

    private func getStageTransitionSummary(projectId: Int64?, since: Date) throws -> [StageTransitionData] {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        let dateFormatter = ISO8601DateFormatter()
        let sinceStr = dateFormatter.string(from: since)

        var transitions: [StageTransitionData] = []

        let stmt: Statement
        if let projectId = projectId {
            stmt = try db.prepare("""
                SELECT from_stage, to_stage, COUNT(*) as cnt
                FROM card_stage_history h
                JOIN cards c ON h.card_id = c.id
                WHERE c.project_id = ? AND h.changed_at >= ?
                GROUP BY from_stage, to_stage
                ORDER BY cnt DESC
            """, projectId, sinceStr)
        } else {
            stmt = try db.prepare("""
                SELECT from_stage, to_stage, COUNT(*) as cnt
                FROM card_stage_history
                WHERE changed_at >= ?
                GROUP BY from_stage, to_stage
                ORDER BY cnt DESC
            """, sinceStr)
        }

        for row in stmt {
            let fromStage = (row[0] as? String).flatMap { CardStage(rawValue: $0) }
            let toStage = CardStage(rawValue: row[1] as! String) ?? .ideas
            let count = Int(row[2] as! Int64)

            transitions.append(StageTransitionData(
                fromStage: fromStage,
                toStage: toStage,
                count: count,
                averageDays: 0
            ))
        }

        return transitions
    }

    // MARK: - Timeline Data

    func getTimelineData(projectId: Int64?, period: TimePeriod, granularity: Calendar.Component = .day) throws -> [TimelineDataPoint] {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        let dateFormatter = ISO8601DateFormatter()
        let range = period.dateRange

        var dataPoints: [TimelineDataPoint] = []

        let stmt: Statement
        if let projectId = projectId {
            stmt = try db.prepare("SELECT stage, created_at FROM cards WHERE project_id = ? AND created_at >= ? ORDER BY created_at", projectId, dateFormatter.string(from: range.start))
        } else {
            stmt = try db.prepare("SELECT stage, created_at FROM cards WHERE created_at >= ? ORDER BY created_at", dateFormatter.string(from: range.start))
        }

        var stageCountsByDate: [Date: [CardStage: Int]] = [:]
        let calendar = Calendar.current

        for row in stmt {
            let stage = CardStage(rawValue: row[0] as! String) ?? .ideas
            if let dateStr = row[1] as? String,
               let date = dateFormatter.date(from: dateStr) {
                let dayStart = calendar.startOfDay(for: date)

                if stageCountsByDate[dayStart] == nil {
                    stageCountsByDate[dayStart] = [:]
                }
                stageCountsByDate[dayStart]![stage, default: 0] += 1
            }
        }

        // Convert to timeline data points
        for (date, stageCounts) in stageCountsByDate.sorted(by: { $0.key < $1.key }) {
            for (stage, count) in stageCounts {
                dataPoints.append(TimelineDataPoint(date: date, stage: stage, count: count))
            }
        }

        return dataPoints
    }

    // MARK: - Recent Achievements

    func getRecentAchievements(projectId: Int64?, limit: Int = 10) throws -> [Achievement] {
        guard let db = db else {
            throw AppError.databaseError("Database not initialized")
        }

        var achievements: [Achievement] = []
        let dateFormatter = ISO8601DateFormatter()

        // Get recently shipped cards (moved to production)
        do {
            let shippedStmt: Statement
            if let projectId = projectId {
                shippedStmt = try db.prepare("""
                    SELECT c.title, h.changed_at
                    FROM card_stage_history h
                    JOIN cards c ON h.card_id = c.id
                    WHERE c.project_id = ? AND h.to_stage = 'production'
                    ORDER BY h.changed_at DESC
                    LIMIT ?
                """, projectId, limit)
            } else {
                shippedStmt = try db.prepare("""
                    SELECT c.title, h.changed_at
                    FROM card_stage_history h
                    JOIN cards c ON h.card_id = c.id
                    WHERE h.to_stage = 'production'
                    ORDER BY h.changed_at DESC
                    LIMIT ?
                """, limit)
            }

            for row in shippedStmt {
                let title = row[0] as! String
                let date = dateFormatter.date(from: row[1] as! String) ?? Date()

                achievements.append(Achievement(
                    title: title,
                    subtitle: "Shipped to Production",
                    date: date,
                    type: .shipped
                ))
            }
        } catch {
            // Table might not exist
        }

        // Get achieved objectives
        do {
            let objStmt: Statement
            if let projectId = projectId {
                objStmt = try db.prepare("""
                    SELECT title, updated_at FROM objectives
                    WHERE project_id = ? AND status = 'achieved'
                    ORDER BY updated_at DESC
                    LIMIT ?
                """, projectId, limit)
            } else {
                objStmt = try db.prepare("""
                    SELECT title, updated_at FROM objectives
                    WHERE status = 'achieved'
                    ORDER BY updated_at DESC
                    LIMIT ?
                """, limit)
            }

            for row in objStmt {
                let title = row[0] as! String
                let date = dateFormatter.date(from: row[1] as? String ?? "") ?? Date()

                achievements.append(Achievement(
                    title: title,
                    subtitle: "Objective Completed",
                    date: date,
                    type: .objectiveCompleted
                ))
            }
        } catch {
            // Table might not exist
        }

        // Sort by date and limit
        return achievements.sorted { $0.date > $1.date }.prefix(limit).map { $0 }
    }
}
