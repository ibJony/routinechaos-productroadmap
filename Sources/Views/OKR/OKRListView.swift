import SwiftUI

struct OKRListView: View {
    @EnvironmentObject var roadmapStore: RoadmapStore
    @StateObject private var okrStore = OKRStore()

    @State private var showCreateObjective = false
    @State private var selectedObjective: Objective?
    @State private var expandedObjectives: Set<Int64> = []

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Objectives & Key Results")
                        .font(.title2)
                        .fontWeight(.semibold)

                    if let project = roadmapStore.selectedProject {
                        Text(project.name)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                Button {
                    showCreateObjective = true
                } label: {
                    Label("New Objective", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()

            Divider()

            if okrStore.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if okrStore.objectives.isEmpty {
                emptyStateView
            } else {
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ForEach(okrStore.objectives) { objective in
                            ObjectiveCardView(
                                objective: objective,
                                isExpanded: expandedObjectives.contains(objective.id!),
                                onToggleExpand: { toggleExpanded(objective) },
                                onEdit: { selectedObjective = objective },
                                onDelete: { okrStore.deleteObjective(objective) },
                                onUpdateKR: { kr, value in
                                    okrStore.updateKeyResultProgress(kr, newValue: value)
                                },
                                onAddKR: { showCreateKRSheet(for: objective) },
                                onDeleteKR: { okrStore.deleteKeyResult($0) }
                            )
                        }
                    }
                    .padding()
                }
            }
        }
        .onAppear {
            if let projectId = roadmapStore.selectedProject?.id {
                okrStore.loadObjectives(forProject: projectId)
            }
        }
        .onChange(of: roadmapStore.selectedProject?.id) { _, newValue in
            if let projectId = newValue {
                okrStore.loadObjectives(forProject: projectId)
            }
        }
        .sheet(isPresented: $showCreateObjective) {
            if let projectId = roadmapStore.selectedProject?.id {
                ObjectiveEditorSheet(projectId: projectId) { objective in
                    okrStore.createObjective(objective)
                }
            }
        }
        .sheet(item: $selectedObjective) { objective in
            ObjectiveEditorSheet(objective: objective) { updated in
                okrStore.updateObjective(updated)
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "target")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)

            Text("No Objectives Yet")
                .font(.title3)
                .fontWeight(.medium)

            Text("Create objectives and key results to track your team's progress")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 300)

            Button {
                showCreateObjective = true
            } label: {
                Label("Create Objective", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    private func toggleExpanded(_ objective: Objective) {
        guard let id = objective.id else { return }
        if expandedObjectives.contains(id) {
            expandedObjectives.remove(id)
        } else {
            expandedObjectives.insert(id)
        }
    }

    @State private var objectiveForNewKR: Objective?

    private func showCreateKRSheet(for objective: Objective) {
        objectiveForNewKR = objective
    }
}

// MARK: - Objective Card View

struct ObjectiveCardView: View {
    let objective: Objective
    let isExpanded: Bool
    let onToggleExpand: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void
    let onUpdateKR: (KeyResult, Double) -> Void
    let onAddKR: () -> Void
    let onDeleteKR: (KeyResult) -> Void

    @State private var showAddKR = false
    @StateObject private var okrStore = OKRStore()

    var body: some View {
        VStack(spacing: 0) {
            // Header
            Button(action: onToggleExpand) {
                HStack(spacing: 12) {
                    // Status icon
                    Image(systemName: objective.status.icon)
                        .foregroundStyle(statusColor)
                        .font(.title3)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(objective.title)
                            .font(.headline)
                            .foregroundStyle(.primary)

                        HStack(spacing: 8) {
                            if let timeFrame = objective.timeFrame {
                                Label(timeFrame, systemImage: "calendar")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Text("\(objective.keyResults.count) KRs")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer()

                    // Progress
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("\(Int(objective.overallProgress))%")
                            .font(.headline)
                            .foregroundStyle(progressColor)

                        ProgressView(value: objective.overallProgress / 100)
                            .frame(width: 60)
                            .tint(progressColor)
                    }

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .buttonStyle(.plain)
            .contextMenu {
                Button {
                    onEdit()
                } label: {
                    Label("Edit Objective", systemImage: "pencil")
                }

                Divider()

                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }

            // Expanded content - Key Results
            if isExpanded {
                Divider()

                VStack(spacing: 12) {
                    ForEach(objective.keyResults) { kr in
                        KeyResultRowView(
                            keyResult: kr,
                            onUpdateProgress: { onUpdateKR(kr, $0) },
                            onDelete: { onDeleteKR(kr) }
                        )
                    }

                    Button {
                        showAddKR = true
                    } label: {
                        Label("Add Key Result", systemImage: "plus")
                            .font(.subheadline)
                    }
                    .buttonStyle(.bordered)
                }
                .padding()
            }
        }
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .sheet(isPresented: $showAddKR) {
            if let objId = objective.id {
                KeyResultEditorSheet(objectiveId: objId) { kr in
                    okrStore.createKeyResult(kr, for: objective)
                }
            }
        }
    }

    private var statusColor: Color {
        switch objective.status {
        case .active: return .blue
        case .achieved: return .green
        case .missed: return .red
        case .cancelled: return .gray
        }
    }

    private var progressColor: Color {
        let progress = objective.overallProgress
        if progress >= 70 { return .green }
        if progress >= 40 { return .orange }
        return .red
    }
}

// MARK: - Key Result Row View

struct KeyResultRowView: View {
    let keyResult: KeyResult
    let onUpdateProgress: (Double) -> Void
    let onDelete: () -> Void

    @State private var isEditing = false
    @State private var editValue: Double = 0

    var body: some View {
        HStack(spacing: 12) {
            // Status indicator
            Image(systemName: keyResult.status.icon)
                .foregroundStyle(statusColor)

            VStack(alignment: .leading, spacing: 4) {
                Text(keyResult.title)
                    .font(.subheadline)

                HStack(spacing: 4) {
                    Text(keyResult.formattedCurrent)
                        .font(.caption)
                        .fontWeight(.medium)

                    Text("/")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Text(keyResult.formattedTarget)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            // Progress bar
            VStack(alignment: .trailing, spacing: 4) {
                Text("\(Int(keyResult.progressPercentage))%")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundStyle(statusColor)

                ProgressView(value: keyResult.progressPercentage / 100)
                    .frame(width: 80)
                    .tint(statusColor)
            }

            // Edit button
            Button {
                editValue = keyResult.currentValue
                isEditing = true
            } label: {
                Image(systemName: "slider.horizontal.3")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(NSColor.controlBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
        .contextMenu {
            Button(role: .destructive) {
                onDelete()
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
        .sheet(isPresented: $isEditing) {
            VStack(spacing: 20) {
                Text("Update Progress")
                    .font(.headline)

                Text(keyResult.title)
                    .foregroundStyle(.secondary)

                HStack {
                    Text(keyResult.measurementType.displayName)
                    TextField("Value", value: $editValue, format: .number)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 100)
                    if let unit = keyResult.unitOfMeasure {
                        Text(unit)
                    }
                }

                Slider(value: $editValue, in: 0...keyResult.targetValue * 1.2)

                HStack {
                    Button("Cancel") {
                        isEditing = false
                    }
                    .buttonStyle(.bordered)

                    Spacer()

                    Button("Save") {
                        onUpdateProgress(editValue)
                        isEditing = false
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding()
            .frame(width: 350)
        }
    }

    private var statusColor: Color {
        switch keyResult.status {
        case .onTrack: return .green
        case .atRisk: return .orange
        case .behind: return .red
        case .achieved: return .blue
        }
    }
}

#Preview {
    OKRListView()
        .environmentObject(RoadmapStore())
        .frame(width: 600, height: 500)
}
