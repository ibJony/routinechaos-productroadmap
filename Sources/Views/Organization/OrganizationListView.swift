import SwiftUI

struct OrganizationListView: View {
    @StateObject private var organizationService = OrganizationService.shared
    @State private var showCreateSheet = false
    @State private var selectedOrganization: Organization?

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Organizations")
                    .font(.title2)
                    .fontWeight(.semibold)

                Spacer()

                Button {
                    showCreateSheet = true
                } label: {
                    Label("New Organization", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()

            Divider()

            if organizationService.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if organizationService.organizations.isEmpty {
                emptyStateView
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(organizationService.organizations) { org in
                            OrganizationRowView(organization: org) {
                                selectedOrganization = org
                            }
                        }
                    }
                    .padding()
                }
            }
        }
        .sheet(isPresented: $showCreateSheet) {
            CreateOrganizationSheet()
        }
        .sheet(item: $selectedOrganization) { org in
            OrganizationSettingsView(organization: org)
        }
        .task {
            do {
                _ = try await organizationService.fetchOrganizations()
            } catch {
                ToastManager.shared.showError("Failed to load organizations", message: error.localizedDescription)
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "building.2")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)

            Text("No Organizations")
                .font(.title3)
                .fontWeight(.medium)

            Text("Create an organization to collaborate with your team")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                showCreateSheet = true
            } label: {
                Label("Create Organization", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

struct OrganizationRowView: View {
    let organization: Organization
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 16) {
                // Logo placeholder
                Circle()
                    .fill(Color.accentColor.opacity(0.2))
                    .frame(width: 48, height: 48)
                    .overlay {
                        Text(organization.name.prefix(1).uppercased())
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundStyle(.tint)
                    }

                VStack(alignment: .leading, spacing: 4) {
                    Text(organization.name)
                        .font(.headline)
                        .foregroundStyle(.primary)

                    if let description = organization.description, !description.isEmpty {
                        Text(description)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Text("@\(organization.slug)")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundStyle(.tertiary)
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    OrganizationListView()
        .frame(width: 500, height: 400)
}
