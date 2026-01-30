import Foundation
import SwiftUI

@MainActor
class DashboardStore: ObservableObject {
    @Published var metrics: DashboardMetrics?
    @Published var timelineData: [TimelineDataPoint] = []
    @Published var achievements: [Achievement] = []
    @Published var selectedPeriod: TimePeriod = .month
    @Published var isLoading = false

    private let analyticsService = AnalyticsService.shared
    private let toastManager = ToastManager.shared

    // MARK: - Load Dashboard Data

    func loadDashboard(projectId: Int64?) {
        isLoading = true

        do {
            metrics = try analyticsService.getDashboardMetrics(projectId: projectId, period: selectedPeriod)
            timelineData = try analyticsService.getTimelineData(projectId: projectId, period: selectedPeriod)
            achievements = try analyticsService.getRecentAchievements(projectId: projectId)
        } catch {
            toastManager.showError("Failed to load dashboard", message: error.localizedDescription)
        }

        isLoading = false
    }

    func changePeriod(_ period: TimePeriod, projectId: Int64?) {
        selectedPeriod = period
        loadDashboard(projectId: projectId)
    }

    // MARK: - Record Stage Change (called from RoadmapStore)

    func recordStageChange(cardId: Int64, from: CardStage?, to: CardStage) {
        do {
            try analyticsService.recordStageChange(cardId: cardId, from: from, to: to)
        } catch {
            // Silent failure - analytics shouldn't block main functionality
            print("Failed to record stage change: \(error)")
        }
    }
}
