import SwiftUI

struct CreateTeamSheet: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var teamService = TeamService.shared

    let organizationId: UUID

    @State private var name = ""
    @State private var description = ""
    @State private var isCreating = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Create Team")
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
                    TextField("Team Name", text: $name)
                        .textFieldStyle(.roundedBorder)

                    TextField("Description (optional)", text: $description, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .lineLimit(3...5)
                } header: {
                    Text("Team Details")
                }

                Section {
                    HStack {
                        Image(systemName: "info.circle")
                            .foregroundStyle(.blue)
                        Text("You will be added as the Product Owner of this team.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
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
                    createTeam()
                }
                .buttonStyle(.borderedProminent)
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || isCreating)
            }
            .padding()
        }
        .frame(width: 400, height: 320)
    }

    private func createTeam() {
        isCreating = true

        Task {
            do {
                _ = try await teamService.createTeam(
                    organizationId: organizationId,
                    name: name.trimmingCharacters(in: .whitespaces),
                    description: description.isEmpty ? nil : description
                )
                ToastManager.shared.showSuccess("Team created")
                dismiss()
            } catch {
                ToastManager.shared.showError("Failed to create team", message: error.localizedDescription)
            }
            isCreating = false
        }
    }
}

#Preview {
    CreateTeamSheet(organizationId: UUID())
}
