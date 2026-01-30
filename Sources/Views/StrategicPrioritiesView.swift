import SwiftUI

// MARK: - Strategic Priorities List View

struct StrategicPrioritiesView: View {
    @EnvironmentObject var roadmapStore: RoadmapStore
    @State private var priorities: [StrategicPriority] = []
    @State private var showAddSheet = false
    @State private var selectedPriority: StrategicPriority?
    @State private var isLoading = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Strategic Priorities")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundColor(Color(NSColor.labelColor))

                    Text("Define focus areas to categorize and prioritize initiatives")
                        .font(.caption)
                        .foregroundColor(Color(NSColor.secondaryLabelColor))
                }

                Spacer()

                Button {
                    showAddSheet = true
                } label: {
                    Label("Add Priority", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .background(.bar)

            Divider()

            if isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if priorities.isEmpty {
                emptyStateView
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(priorities) { priority in
                            PriorityCardView(priority: priority) {
                                selectedPriority = priority
                            } onDelete: {
                                deletePriority(priority)
                            }
                        }
                    }
                    .padding()
                }
            }
        }
        .sheet(isPresented: $showAddSheet) {
            if let projectId = roadmapStore.selectedProject?.id {
                PriorityEditorSheet(projectId: projectId, priority: nil) { newPriority in
                    priorities.append(newPriority)
                    priorities.sort { $0.sortOrder < $1.sortOrder }
                }
            }
        }
        .sheet(item: $selectedPriority) { priority in
            PriorityEditorSheet(projectId: priority.projectId, priority: priority) { updatedPriority in
                if let index = priorities.firstIndex(where: { $0.id == updatedPriority.id }) {
                    priorities[index] = updatedPriority
                }
            }
        }
        .onAppear {
            loadPriorities()
        }
        .onChange(of: roadmapStore.selectedProject?.id) { _, _ in
            loadPriorities()
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "flag.fill")
                .font(.system(size: 48))
                .foregroundColor(Color(NSColor.tertiaryLabelColor))

            VStack(spacing: 8) {
                Text("No Strategic Priorities")
                    .font(.headline)
                    .foregroundColor(Color(NSColor.labelColor))

                Text("Add priorities to categorize and focus your initiatives.")
                    .font(.subheadline)
                    .foregroundColor(Color(NSColor.secondaryLabelColor))
                    .multilineTextAlignment(.center)
            }

            Button {
                showAddSheet = true
            } label: {
                Label("Add Priority", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)

            // Suggested priorities
            if let projectId = roadmapStore.selectedProject?.id {
                VStack(spacing: 8) {
                    Text("Or start with suggested priorities:")
                        .font(.caption)
                        .foregroundColor(Color(NSColor.secondaryLabelColor))

                    Button {
                        createSuggestedPriorities(for: projectId)
                    } label: {
                        Label("Use Suggested Priorities", systemImage: "wand.and.stars")
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.top, 8)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(40)
    }

    private func loadPriorities() {
        guard let projectId = roadmapStore.selectedProject?.id else {
            priorities = []
            return
        }

        isLoading = true
        do {
            priorities = try DatabaseService.shared.getStrategicPriorities(forProject: projectId)
        } catch {
            print("Error loading priorities: \(error)")
        }
        isLoading = false
    }

    private func deletePriority(_ priority: StrategicPriority) {
        do {
            try DatabaseService.shared.deleteStrategicPriority(priority)
            priorities.removeAll { $0.id == priority.id }
        } catch {
            print("Error deleting priority: \(error)")
        }
    }

    private func createSuggestedPriorities(for projectId: Int64) {
        let suggested = StrategicPriority.suggestedPriorities(for: projectId)
        for priority in suggested {
            do {
                let created = try DatabaseService.shared.createStrategicPriority(priority)
                priorities.append(created)
            } catch {
                print("Error creating priority: \(error)")
            }
        }
    }
}

// MARK: - Priority Card View

struct PriorityCardView: View {
    let priority: StrategicPriority
    var onEdit: () -> Void
    var onDelete: () -> Void

    @State private var isHovering = false
    @State private var linkedCardsCount = 0

    var body: some View {
        HStack(spacing: 16) {
            // Color indicator
            RoundedRectangle(cornerRadius: 4)
                .fill(priority.color)
                .frame(width: 6, height: 50)

            // Info
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(priority.name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Color(NSColor.labelColor))

                    if !priority.isActive {
                        Text("Inactive")
                            .font(.caption2)
                            .foregroundColor(.orange)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.15), in: Capsule())
                    }
                }

                if let description = priority.description {
                    Text(description)
                        .font(.system(size: 13))
                        .foregroundColor(Color(NSColor.secondaryLabelColor))
                        .lineLimit(2)
                }

                // Stats
                HStack(spacing: 12) {
                    Label("\(linkedCardsCount) initiatives", systemImage: "doc.text")
                        .font(.caption)
                        .foregroundColor(Color(NSColor.tertiaryLabelColor))
                }
            }

            Spacer()

            // Actions
            if isHovering {
                HStack(spacing: 8) {
                    Button {
                        onEdit()
                    } label: {
                        Image(systemName: "pencil")
                    }
                    .buttonStyle(.bordered)

                    Button(role: .destructive) {
                        onDelete()
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(
                    isHovering ? priority.color.opacity(0.5) : Color(NSColor.separatorColor).opacity(0.5),
                    lineWidth: 1
                )
        )
        .onHover { hovering in
            isHovering = hovering
        }
        .onAppear {
            loadLinkedCardsCount()
        }
    }

    private func loadLinkedCardsCount() {
        guard let priorityId = priority.id else { return }
        do {
            linkedCardsCount = try DatabaseService.shared.getCardsLinkedToPriority(priorityId: priorityId).count
        } catch {
            print("Error loading linked cards: \(error)")
        }
    }
}

// MARK: - Priority Editor Sheet

struct PriorityEditorSheet: View {
    @Environment(\.dismiss) var dismiss

    let projectId: Int64
    let priority: StrategicPriority?
    var onSave: (StrategicPriority) -> Void

    @State private var name = ""
    @State private var description = ""
    @State private var selectedColor = StrategicPriority.defaultColors[0]
    @State private var isActive = true

    var isEditing: Bool { priority != nil }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text(isEditing ? "Edit Priority" : "New Priority")
                    .font(.headline)
                Spacer()
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(.bordered)
            }
            .padding()

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Name
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Name")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(Color(NSColor.secondaryLabelColor))

                        TextField("e.g., User Growth, Revenue, Innovation", text: $name)
                            .textFieldStyle(.roundedBorder)
                    }

                    // Description
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Description")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(Color(NSColor.secondaryLabelColor))

                        TextField("Brief description of this priority area", text: $description)
                            .textFieldStyle(.roundedBorder)
                    }

                    // Color
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Color")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(Color(NSColor.secondaryLabelColor))

                        LazyVGrid(columns: Array(repeating: GridItem(.fixed(36), spacing: 8), count: 5), spacing: 8) {
                            ForEach(StrategicPriority.defaultColors, id: \.self) { colorHex in
                                Circle()
                                    .fill(Color(hex: colorHex))
                                    .frame(width: 32, height: 32)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Color.white, lineWidth: selectedColor == colorHex ? 3 : 0)
                                    )
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Color(NSColor.separatorColor), lineWidth: 1)
                                    )
                                    .onTapGesture {
                                        selectedColor = colorHex
                                    }
                            }
                        }
                    }

                    // Active toggle
                    Toggle("Active", isOn: $isActive)
                        .toggleStyle(.switch)
                }
                .padding()
            }

            Divider()

            // Footer
            HStack {
                Spacer()
                Button("Save") {
                    save()
                }
                .buttonStyle(.borderedProminent)
                .disabled(name.isEmpty)
            }
            .padding()
        }
        .frame(width: 400, height: 450)
        .onAppear {
            if let priority = priority {
                name = priority.name
                description = priority.description ?? ""
                selectedColor = priority.colorHex
                isActive = priority.isActive
            }
        }
    }

    private func save() {
        if var existing = priority {
            existing.name = name
            existing.description = description.isEmpty ? nil : description
            existing.colorHex = selectedColor
            existing.isActive = isActive

            do {
                try DatabaseService.shared.updateStrategicPriority(existing)
                onSave(existing)
                dismiss()
            } catch {
                print("Error updating priority: \(error)")
            }
        } else {
            let newPriority = StrategicPriority(
                projectId: projectId,
                name: name,
                description: description.isEmpty ? nil : description,
                colorHex: selectedColor,
                sortOrder: 0,
                isActive: isActive
            )

            do {
                let created = try DatabaseService.shared.createStrategicPriority(newPriority)
                onSave(created)
                dismiss()
            } catch {
                print("Error creating priority: \(error)")
            }
        }
    }
}

#Preview {
    StrategicPrioritiesView()
        .environmentObject(RoadmapStore())
}
