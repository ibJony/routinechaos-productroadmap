import SwiftUI

struct ProjectSelectorView: View {
    @EnvironmentObject var roadmapStore: RoadmapStore
    @State private var showingNewProject = false
    @State private var showingManageProjects = false

    var body: some View {
        Menu {
            // Project list
            ForEach(roadmapStore.projects) { project in
                Button {
                    roadmapStore.selectProject(project)
                } label: {
                    HStack {
                        Circle()
                            .fill(project.color)
                            .frame(width: 8, height: 8)
                        Text(project.name)
                        if project.id == roadmapStore.selectedProject?.id {
                            Spacer()
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }

            Divider()

            // New project
            Button {
                showingNewProject = true
            } label: {
                Label("New Project...", systemImage: "plus")
            }

            // Manage projects
            Button {
                showingManageProjects = true
            } label: {
                Label("Manage Projects...", systemImage: "folder.badge.gearshape")
            }
        } label: {
            HStack(spacing: 8) {
                if let project = roadmapStore.selectedProject {
                    Circle()
                        .fill(project.color)
                        .frame(width: 10, height: 10)
                    Text(project.name)
                        .font(.system(size: 14, weight: .medium))
                } else {
                    Text("Select Project")
                        .font(.system(size: 14, weight: .medium))
                }
                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color(NSColor.controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color(NSColor.separatorColor), lineWidth: 1)
            )
        }
        .menuStyle(.borderlessButton)
        .sheet(isPresented: $showingNewProject) {
            NewProjectSheet()
                .environmentObject(roadmapStore)
        }
        .sheet(isPresented: $showingManageProjects) {
            ManageProjectsSheet()
                .environmentObject(roadmapStore)
        }
    }
}

// MARK: - New Project Sheet

struct NewProjectSheet: View {
    @EnvironmentObject var roadmapStore: RoadmapStore
    @Environment(\.dismiss) var dismiss

    var onProjectCreated: (() -> Void)?

    @State private var name = ""
    @State private var description = ""
    @State private var selectedColorHex = "#6B4C9A"

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("New Project")
                    .font(.headline)
                Spacer()
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(.plain)
                .foregroundColor(.secondary)
            }
            .padding()

            Divider()

            // Form
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Name")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    TextField("Project name", text: $name)
                        .textFieldStyle(.roundedBorder)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Description (optional)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    TextField("Brief description", text: $description)
                        .textFieldStyle(.roundedBorder)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Color")
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    HStack(spacing: 8) {
                        ForEach(Project.availableColors, id: \.hex) { color in
                            Button {
                                selectedColorHex = color.hex
                            } label: {
                                Circle()
                                    .fill(Color(hex: color.hex))
                                    .frame(width: 28, height: 28)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.white, lineWidth: selectedColorHex == color.hex ? 2 : 0)
                                    )
                                    .overlay(
                                        Circle()
                                            .stroke(Color.black.opacity(0.2), lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                            .help(color.name)
                        }
                    }
                }
            }
            .padding()

            Divider()

            // Footer
            HStack {
                Spacer()
                Button("Create Project") {
                    roadmapStore.createProject(
                        name: name,
                        description: description.isEmpty ? nil : description,
                        colorHex: selectedColorHex
                    )
                    onProjectCreated?()
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding()
        }
        .frame(width: 400)
    }
}

// MARK: - Manage Projects Sheet

struct ManageProjectsSheet: View {
    @EnvironmentObject var roadmapStore: RoadmapStore
    @Environment(\.dismiss) var dismiss

    @State private var editingProject: Project?
    @State private var showDeleteConfirmation = false
    @State private var projectToDelete: Project?

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Manage Projects")
                    .font(.headline)
                Spacer()
                Button("Done") {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()

            Divider()

            // Project list
            List {
                ForEach(roadmapStore.projects) { project in
                    HStack {
                        Circle()
                            .fill(project.color)
                            .frame(width: 12, height: 12)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(project.name)
                                .font(.system(size: 14, weight: .medium))
                            if let description = project.description, !description.isEmpty {
                                Text(description)
                                    .font(.system(size: 12))
                                    .foregroundColor(.secondary)
                            }
                        }

                        Spacer()

                        if project.id == roadmapStore.selectedProject?.id {
                            Text("Active")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(Color.secondary.opacity(0.1))
                                )
                        }

                        Button {
                            editingProject = project
                        } label: {
                            Image(systemName: "pencil")
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)

                        Button {
                            projectToDelete = project
                            showDeleteConfirmation = true
                        } label: {
                            Image(systemName: "trash")
                                .foregroundColor(.red.opacity(0.8))
                        }
                        .buttonStyle(.plain)
                        .disabled(roadmapStore.projects.count <= 1)
                    }
                    .padding(.vertical, 4)
                }
            }
            .listStyle(.inset)
        }
        .frame(width: 500, height: 400)
        .sheet(item: $editingProject) { project in
            EditProjectSheet(project: project)
                .environmentObject(roadmapStore)
        }
        .alert("Delete Project?", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                if let project = projectToDelete {
                    roadmapStore.deleteProject(project)
                }
            }
        } message: {
            Text("This will permanently delete the project and all its cards. This action cannot be undone.")
        }
    }
}

// MARK: - Edit Project Sheet

struct EditProjectSheet: View {
    @EnvironmentObject var roadmapStore: RoadmapStore
    @Environment(\.dismiss) var dismiss

    let project: Project

    @State private var name: String
    @State private var description: String
    @State private var selectedColorHex: String
    @State private var selectedOrganizationId: String?
    @State private var selectedTeamId: String?

    // Organizations and teams loaded from local storage
    @State private var organizations: [Organization] = []
    @State private var teams: [Team] = []

    init(project: Project) {
        self.project = project
        _name = State(initialValue: project.name)
        _description = State(initialValue: project.description ?? "")
        _selectedColorHex = State(initialValue: project.colorHex)
        _selectedOrganizationId = State(initialValue: project.organizationId)
        _selectedTeamId = State(initialValue: project.teamId)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Edit Project")
                    .font(.headline)
                Spacer()
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(.plain)
                .foregroundColor(.secondary)
            }
            .padding()

            Divider()

            ScrollView {
                // Form
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Name")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        TextField("Project name", text: $name)
                            .textFieldStyle(.roundedBorder)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Description (optional)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        TextField("Brief description", text: $description)
                            .textFieldStyle(.roundedBorder)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Color")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        HStack(spacing: 8) {
                            ForEach(Project.availableColors, id: \.hex) { color in
                                Button {
                                    selectedColorHex = color.hex
                                } label: {
                                    Circle()
                                        .fill(Color(hex: color.hex))
                                        .frame(width: 28, height: 28)
                                        .overlay(
                                            Circle()
                                                .stroke(Color.white, lineWidth: selectedColorHex == color.hex ? 2 : 0)
                                        )
                                        .overlay(
                                            Circle()
                                                .stroke(Color.black.opacity(0.2), lineWidth: 1)
                                        )
                                }
                                .buttonStyle(.plain)
                                .help(color.name)
                            }
                        }
                    }

                    Divider()
                        .padding(.vertical, 8)

                    // Organization & Team Assignment
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Team Assignment")
                            .font(.subheadline)
                            .fontWeight(.medium)

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Organization")
                                .font(.caption)
                                .foregroundColor(.secondary)

                            Picker("Organization", selection: $selectedOrganizationId) {
                                Text("None").tag(nil as String?)
                                ForEach(organizations) { org in
                                    Text(org.name).tag(org.id?.uuidString as String?)
                                }
                            }
                            .pickerStyle(.menu)
                            .onChange(of: selectedOrganizationId) { _, newValue in
                                // Reset team when organization changes
                                selectedTeamId = nil
                                loadTeams(for: newValue)
                            }
                        }

                        if selectedOrganizationId != nil && !teams.isEmpty {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Team")
                                    .font(.caption)
                                    .foregroundColor(.secondary)

                                Picker("Team", selection: $selectedTeamId) {
                                    Text("None (Org-wide)").tag(nil as String?)
                                    ForEach(teams) { team in
                                        Text(team.name).tag(team.id?.uuidString as String?)
                                    }
                                }
                                .pickerStyle(.menu)
                            }
                        }

                        Text("Assigning to a team allows team members to collaborate on this project.")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
                .padding()
            }

            Divider()

            // Footer
            HStack {
                Spacer()
                Button("Save Changes") {
                    var updatedProject = project
                    updatedProject.name = name
                    updatedProject.description = description.isEmpty ? nil : description
                    updatedProject.colorHex = selectedColorHex
                    updatedProject.organizationId = selectedOrganizationId
                    updatedProject.teamId = selectedTeamId
                    roadmapStore.updateProject(updatedProject)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding()
        }
        .frame(width: 450, height: 500)
        .onAppear {
            loadOrganizations()
            if let orgId = selectedOrganizationId {
                loadTeams(for: orgId)
            }
        }
    }

    private func loadOrganizations() {
        do {
            organizations = try DatabaseService.shared.getLocalOrganizations()
        } catch {
            print("Failed to load organizations: \(error)")
        }
    }

    private func loadTeams(for organizationId: String?) {
        guard let orgIdString = organizationId,
              let orgUUID = UUID(uuidString: orgIdString) else {
            teams = []
            return
        }
        do {
            teams = try DatabaseService.shared.getLocalTeams(forOrganization: orgUUID)
        } catch {
            print("Failed to load teams: \(error)")
        }
    }
}
