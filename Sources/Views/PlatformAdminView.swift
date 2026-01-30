import SwiftUI

struct PlatformAdminView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var platformAdminService = PlatformAdminService.shared
    @StateObject private var organizationService = OrganizationService.shared

    @State private var selectedTab = 0
    @State private var selectedOrganization: Organization?
    @State private var showDeleteConfirmation = false
    @State private var organizationToDelete: Organization?
    @State private var newAdminEmail = ""

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Platform Administration")
                        .font(.title2)
                        .fontWeight(.bold)

                    Text("Manage all organizations and platform settings")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding()

            Divider()

            TabView(selection: $selectedTab) {
                // Organizations Tab
                organizationsTab
                    .tabItem {
                        Label("Organizations", systemImage: "building.2")
                    }
                    .tag(0)

                // Platform Admins Tab
                platformAdminsTab
                    .tabItem {
                        Label("Platform Admins", systemImage: "person.badge.key")
                    }
                    .tag(1)
            }
        }
        .frame(width: 700, height: 550)
        .task {
            do {
                _ = try await platformAdminService.fetchAllOrganizations()
            } catch {
                ToastManager.shared.showError("Failed to load organizations")
            }
        }
        .alert("Delete Organization?", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                if let org = organizationToDelete {
                    deleteOrganization(org)
                }
            }
        } message: {
            if let org = organizationToDelete {
                Text("This will permanently delete \"\(org.name)\" and all its teams, projects, and data. This action cannot be undone.")
            }
        }
        .sheet(item: $selectedOrganization) { org in
            OrganizationSettingsView(organization: org)
        }
    }

    // MARK: - Organizations Tab

    private var organizationsTab: some View {
        VStack(spacing: 0) {
            // Stats bar
            HStack(spacing: 24) {
                StatBox(title: "Total Organizations", value: "\(platformAdminService.allOrganizations.count)", icon: "building.2", color: .blue)

                Spacer()

                Button {
                    Task {
                        _ = try? await platformAdminService.fetchAllOrganizations()
                    }
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.bordered)
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))

            Divider()

            if platformAdminService.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if platformAdminService.allOrganizations.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "building.2")
                        .font(.system(size: 48))
                        .foregroundStyle(.tertiary)

                    Text("No Organizations")
                        .font(.headline)

                    Text("Organizations will appear here when users create them.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(platformAdminService.allOrganizations) { org in
                        OrganizationAdminRowView(
                            organization: org,
                            onView: { selectedOrganization = org },
                            onDelete: {
                                organizationToDelete = org
                                showDeleteConfirmation = true
                            }
                        )
                    }
                }
                .listStyle(.inset)
            }
        }
    }

    // MARK: - Platform Admins Tab

    private var platformAdminsTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Platform administrators have full access to manage all organizations.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.horizontal)
                .padding(.top)

            // Add new admin
            HStack {
                TextField("Email address", text: $newAdminEmail)
                    .textFieldStyle(.roundedBorder)

                Button("Add Admin") {
                    if !newAdminEmail.isEmpty {
                        platformAdminService.addPlatformAdminEmail(newAdminEmail)
                        newAdminEmail = ""
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(newAdminEmail.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.horizontal)

            Divider()

            // Current admins list
            List {
                ForEach(platformAdminService.getPlatformAdminEmails(), id: \.self) { email in
                    HStack {
                        Image(systemName: "person.badge.key")
                            .foregroundStyle(.orange)

                        Text(email)
                            .font(.system(.body, design: .monospaced))

                        Spacer()

                        if platformAdminService.getPlatformAdminEmails().count > 1 {
                            Button {
                                platformAdminService.removePlatformAdminEmail(email)
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundStyle(.red)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .listStyle(.inset)

            // Local admin toggle (for offline mode)
            if !AuthService.shared.isAuthenticated {
                Divider()

                Toggle("Enable Platform Admin (Offline Mode)", isOn: Binding(
                    get: { platformAdminService.isPlatformAdmin },
                    set: { platformAdminService.setLocalPlatformAdmin($0) }
                ))
                .padding()
                .background(Color(NSColor.controlBackgroundColor))
            }
        }
    }

    private func deleteOrganization(_ org: Organization) {
        Task {
            do {
                try await platformAdminService.deleteOrganization(org)
                ToastManager.shared.showSuccess("Organization deleted")
            } catch {
                ToastManager.shared.showError("Failed to delete organization")
            }
        }
    }
}

// MARK: - Supporting Views

struct StatBox: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)

            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.title2)
                    .fontWeight(.bold)

                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct OrganizationAdminRowView: View {
    let organization: Organization
    let onView: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.accentColor.opacity(0.15))
                    .frame(width: 40, height: 40)

                Image(systemName: "building.2")
                    .foregroundColor(.accentColor)
            }

            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(organization.name)
                    .font(.headline)

                HStack(spacing: 8) {
                    if let slug = organization.slug {
                        Text("@\(slug)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if let createdAt = organization.createdAt {
                        Text("Created \(createdAt, style: .date)")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
            }

            Spacer()

            // Actions
            Button {
                onView()
            } label: {
                Image(systemName: "eye")
            }
            .buttonStyle(.bordered)
            .help("View Organization")

            Button(role: .destructive) {
                onDelete()
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.bordered)
            .help("Delete Organization")
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    PlatformAdminView()
}
