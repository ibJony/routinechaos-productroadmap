import SwiftUI
import Charts

struct LeadershipDashboardView: View {
    @EnvironmentObject var roadmapStore: RoadmapStore
    @StateObject private var dashboardStore = DashboardStore()

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Dashboard")
                        .font(.title2)
                        .fontWeight(.semibold)

                    if let project = roadmapStore.selectedProject {
                        Text(project.name)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                // Period selector
                Picker("Period", selection: $dashboardStore.selectedPeriod) {
                    ForEach(TimePeriod.allCases.filter { $0 != .custom }, id: \.self) { period in
                        Text(period.rawValue).tag(period)
                    }
                }
                .pickerStyle(.menu)
                .onChange(of: dashboardStore.selectedPeriod) { _, newValue in
                    dashboardStore.changePeriod(newValue, projectId: roadmapStore.selectedProject?.id)
                }
            }
            .padding()

            Divider()

            if dashboardStore.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let metrics = dashboardStore.metrics {
                ScrollView {
                    VStack(spacing: 24) {
                        // Metric cards grid
                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible()),
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 16) {
                            MetricCardView(
                                title: "Total Initiatives",
                                value: "\(metrics.totalInitiatives)",
                                icon: "folder.fill",
                                color: .blue
                            )

                            MetricCardView(
                                title: "Shipped",
                                value: "\(metrics.initiativesShipped)",
                                subtitle: "\(Int(metrics.shippingRate))% rate",
                                icon: "shippingbox.fill",
                                color: .green
                            )

                            MetricCardView(
                                title: "In Progress",
                                value: "\(metrics.initiativesInProgress)",
                                icon: "arrow.triangle.2.circlepath",
                                color: .orange
                            )

                            MetricCardView(
                                title: "Composted",
                                value: "\(metrics.initiativesComposted)",
                                subtitle: "\(Int(metrics.compostRate))% rate",
                                icon: "leaf.fill",
                                color: .gray
                            )
                        }

                        // Stage distribution and OKRs
                        HStack(spacing: 16) {
                            // Stage distribution chart
                            StageDistributionView(metrics: metrics)

                            // OKR summary
                            OKRSummaryView(metrics: metrics)
                        }

                        // Strategic Priorities distribution
                        if !metrics.priorityDistribution.isEmpty {
                            StrategicPrioritiesDistributionView(metrics: metrics)
                        }

                        // Stage flow visualization
                        StageFlowView(transitions: metrics.stageTransitions)

                        // Recent achievements
                        AchievementsListView(achievements: dashboardStore.achievements)
                    }
                    .padding()
                }
            } else {
                emptyStateView
            }
        }
        .onAppear {
            dashboardStore.loadDashboard(projectId: roadmapStore.selectedProject?.id)
        }
        .onChange(of: roadmapStore.selectedProject?.id) { _, newValue in
            dashboardStore.loadDashboard(projectId: newValue)
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "chart.bar.xaxis")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)

            Text("No Data Yet")
                .font(.title3)
                .fontWeight(.medium)

            Text("Start creating and moving cards to see analytics")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

// MARK: - Metric Card View

struct MetricCardView: View {
    let title: String
    let value: String
    var subtitle: String? = nil
    let icon: String
    let color: Color
    var trend: Double? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(color)

                Spacer()

                if let trend = trend {
                    HStack(spacing: 2) {
                        Image(systemName: trend >= 0 ? "arrow.up" : "arrow.down")
                        Text("\(abs(Int(trend)))%")
                    }
                    .font(.caption)
                    .foregroundStyle(trend >= 0 ? .green : .red)
                }
            }

            Text(value)
                .font(.system(size: 32, weight: .bold))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Stage Distribution View

struct StageDistributionView: View {
    let metrics: DashboardMetrics

    var stageData: [(stage: CardStage, count: Int, color: Color)] {
        [
            (.ideas, metrics.ideasCount, Theme.ideas),
            (.exploration, metrics.explorationCount, Theme.exploration),
            (.prototyping, metrics.prototypingCount, Theme.prototyping),
            (.production, metrics.productionCount, Theme.production),
            (.compost, metrics.compostCount, Theme.compost)
        ].filter { $0.count > 0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Stage Distribution")
                .font(.headline)

            if #available(macOS 14.0, *) {
                Chart(stageData, id: \.stage) { item in
                    SectorMark(
                        angle: .value("Count", item.count),
                        innerRadius: .ratio(0.6),
                        angularInset: 2
                    )
                    .foregroundStyle(item.color)
                    .annotation(position: .overlay) {
                        if item.count > 0 {
                            Text("\(item.count)")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundStyle(.white)
                        }
                    }
                }
                .frame(height: 180)
            }

            // Legend
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(stageData, id: \.stage) { item in
                    HStack(spacing: 6) {
                        Circle()
                            .fill(item.color)
                            .frame(width: 8, height: 8)
                        Text(item.stage.displayName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(item.count)")
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - OKR Summary View

struct OKRSummaryView: View {
    let metrics: DashboardMetrics

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("OKR Progress")
                .font(.headline)

            VStack(spacing: 16) {
                // Objectives
                HStack {
                    VStack(alignment: .leading) {
                        Text("Objectives")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("\(metrics.objectivesAchieved)/\(metrics.totalObjectives)")
                            .font(.title2)
                            .fontWeight(.semibold)
                    }

                    Spacer()

                    CircularProgressView(
                        progress: metrics.totalObjectives > 0
                            ? Double(metrics.objectivesAchieved) / Double(metrics.totalObjectives)
                            : 0,
                        color: .blue
                    )
                    .frame(width: 50, height: 50)
                }

                Divider()

                // Key Results
                HStack {
                    VStack(alignment: .leading) {
                        Text("Key Results")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("\(metrics.keyResultsAchieved)/\(metrics.keyResultsTotal)")
                            .font(.title2)
                            .fontWeight(.semibold)
                    }

                    Spacer()

                    CircularProgressView(
                        progress: metrics.keyResultsTotal > 0
                            ? Double(metrics.keyResultsAchieved) / Double(metrics.keyResultsTotal)
                            : 0,
                        color: .green
                    )
                    .frame(width: 50, height: 50)
                }

                Divider()

                // Average Progress
                HStack {
                    Text("Avg. KR Progress")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Spacer()

                    Text("\(Int(metrics.averageKRProgress))%")
                        .font(.title3)
                        .fontWeight(.semibold)
                        .foregroundStyle(progressColor)
                }

                ProgressView(value: metrics.averageKRProgress / 100)
                    .tint(progressColor)
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var progressColor: Color {
        let progress = metrics.averageKRProgress
        if progress >= 70 { return .green }
        if progress >= 40 { return .orange }
        return .red
    }
}

// MARK: - Circular Progress View

struct CircularProgressView: View {
    let progress: Double
    let color: Color

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.2), lineWidth: 6)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(color, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .rotationEffect(.degrees(-90))

            Text("\(Int(progress * 100))%")
                .font(.caption2)
                .fontWeight(.semibold)
        }
    }
}

// MARK: - Stage Flow View

struct StageFlowView: View {
    let transitions: [StageTransitionData]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Stage Flow")
                .font(.headline)

            if transitions.isEmpty {
                Text("No stage transitions recorded yet")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding()
            } else {
                VStack(spacing: 8) {
                    ForEach(transitions.prefix(5)) { transition in
                        HStack {
                            if let from = transition.fromStage {
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(Theme.stageColor(for: from))
                                        .frame(width: 8, height: 8)
                                    Text(from.displayName)
                                        .font(.subheadline)
                                }
                            } else {
                                Text("New")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }

                            Image(systemName: "arrow.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            HStack(spacing: 4) {
                                Circle()
                                    .fill(Theme.stageColor(for: transition.toStage))
                                    .frame(width: 8, height: 8)
                                Text(transition.toStage.displayName)
                                    .font(.subheadline)
                            }

                            Spacer()

                            Text("\(transition.count)")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(Color.accentColor.opacity(0.1))
                                .clipShape(Capsule())
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Achievements List View

struct AchievementsListView: View {
    let achievements: [Achievement]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Recent Achievements")
                .font(.headline)

            if achievements.isEmpty {
                Text("No achievements yet")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding()
            } else {
                VStack(spacing: 8) {
                    ForEach(achievements.prefix(5)) { achievement in
                        HStack(spacing: 12) {
                            Image(systemName: achievement.type.icon)
                                .font(.title3)
                                .foregroundStyle(iconColor(for: achievement.type))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(achievement.title)
                                    .font(.subheadline)
                                    .fontWeight(.medium)

                                Text(achievement.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Text(achievement.date, style: .relative)
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func iconColor(for type: AchievementType) -> Color {
        switch type {
        case .shipped: return .green
        case .keyResultAchieved: return .blue
        case .objectiveCompleted: return .orange
        }
    }
}

// MARK: - Strategic Priorities Distribution View

struct StrategicPrioritiesDistributionView: View {
    let metrics: DashboardMetrics

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Strategic Priorities")
                    .font(.headline)

                Spacer()

                // Summary stats
                HStack(spacing: 16) {
                    Label("\(metrics.cardsWithPriority) tagged", systemImage: "tag.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if metrics.cardsWithoutPriority > 0 {
                        Label("\(metrics.cardsWithoutPriority) untagged", systemImage: "tag.slash")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
            }

            if metrics.priorityDistribution.isEmpty {
                Text("No strategic priorities defined yet")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding()
            } else {
                // Priority bars
                VStack(spacing: 12) {
                    ForEach(metrics.priorityDistribution) { priority in
                        PriorityBarView(priority: priority, maxCount: metrics.priorityDistribution.map(\.cardCount).max() ?? 1)
                    }
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct PriorityBarView: View {
    let priority: PriorityMetric
    let maxCount: Int

    var barWidth: CGFloat {
        guard maxCount > 0 else { return 0 }
        return CGFloat(priority.cardCount) / CGFloat(maxCount)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                // Priority name with color indicator
                HStack(spacing: 8) {
                    Circle()
                        .fill(priority.color)
                        .frame(width: 10, height: 10)

                    Text(priority.name)
                        .font(.subheadline)
                        .fontWeight(.medium)
                }

                Spacer()

                // Stats
                HStack(spacing: 12) {
                    if priority.inProgressCount > 0 {
                        Label("\(priority.inProgressCount)", systemImage: "arrow.triangle.2.circlepath")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }

                    if priority.shippedCount > 0 {
                        Label("\(priority.shippedCount)", systemImage: "shippingbox.fill")
                            .font(.caption)
                            .foregroundStyle(.green)
                    }

                    Text("\(priority.cardCount) total")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.gray.opacity(0.2))
                        .frame(height: 8)

                    // Filled portion
                    RoundedRectangle(cornerRadius: 4)
                        .fill(priority.color)
                        .frame(width: geometry.size.width * barWidth, height: 8)
                }
            }
            .frame(height: 8)
        }
    }
}

#Preview {
    LeadershipDashboardView()
        .environmentObject(RoadmapStore())
        .frame(width: 900, height: 700)
}
