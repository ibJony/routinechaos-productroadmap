import SwiftUI

struct CreateOrganizationSheet: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var organizationService = OrganizationService.shared

    @State private var name = ""
    @State private var slug = ""
    @State private var description = ""
    @State private var isAutoSlug = true
    @State private var isCreating = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Create Organization")
                    .font(.title2)
                    .fontWeight(.bold)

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

            // Form
            Form {
                Section {
                    TextField("Organization Name", text: $name)
                        .textFieldStyle(.roundedBorder)
                        .onChange(of: name) { _, newValue in
                            if isAutoSlug {
                                slug = Organization.generateSlug(from: newValue)
                            }
                        }

                    HStack {
                        Text("@")
                            .foregroundStyle(.secondary)
                        TextField("slug", text: $slug)
                            .textFieldStyle(.roundedBorder)
                            .onChange(of: slug) { _, _ in
                                isAutoSlug = false
                            }
                    }

                    TextField("Description (optional)", text: $description, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .lineLimit(3...5)
                } header: {
                    Text("Organization Details")
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)

            Divider()

            // Footer
            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(.bordered)

                Spacer()

                Button("Create") {
                    createOrganization()
                }
                .buttonStyle(.borderedProminent)
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || isCreating)
            }
            .padding()
        }
        .frame(width: 450, height: 350)
    }

    private func createOrganization() {
        isCreating = true

        Task {
            do {
                _ = try await organizationService.createOrganization(
                    name: name.trimmingCharacters(in: .whitespaces),
                    slug: slug.isEmpty ? nil : slug.lowercased(),
                    description: description.isEmpty ? nil : description
                )
                ToastManager.shared.showSuccess("Organization created")
                dismiss()
            } catch {
                ToastManager.shared.showError("Failed to create organization", message: error.localizedDescription)
            }
            isCreating = false
        }
    }
}

#Preview {
    CreateOrganizationSheet()
}
