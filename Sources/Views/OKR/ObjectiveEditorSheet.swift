import SwiftUI

struct ObjectiveEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let projectId: Int64
    let objective: Objective?
    let onSave: (Objective) -> Void

    @State private var title = ""
    @State private var description = ""
    @State private var timeFrame = ""
    @State private var startDate: Date? = nil
    @State private var endDate: Date? = nil
    @State private var status: ObjectiveStatus = .active
    @State private var hasDateRange = false

    var isEditing: Bool { objective != nil }

    init(projectId: Int64, onSave: @escaping (Objective) -> Void) {
        self.projectId = projectId
        self.objective = nil
        self.onSave = onSave
    }

    init(objective: Objective, onSave: @escaping (Objective) -> Void) {
        self.projectId = objective.projectId
        self.objective = objective
        self.onSave = onSave
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text(isEditing ? "Edit Objective" : "New Objective")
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

            Form {
                Section {
                    TextField("Objective Title", text: $title)
                        .textFieldStyle(.roundedBorder)

                    TextField("Description (optional)", text: $description, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .lineLimit(3...5)
                } header: {
                    Text("Details")
                }

                Section {
                    Picker("Time Frame", selection: $timeFrame) {
                        Text("None").tag("")
                        ForEach(Objective.commonTimeFrames, id: \.self) { tf in
                            Text(tf).tag(tf)
                        }
                    }
                    .pickerStyle(.menu)

                    Toggle("Specific Date Range", isOn: $hasDateRange)

                    if hasDateRange {
                        DatePicker("Start Date", selection: Binding(
                            get: { startDate ?? Date() },
                            set: { startDate = $0 }
                        ), displayedComponents: .date)

                        DatePicker("End Date", selection: Binding(
                            get: { endDate ?? Date().addingTimeInterval(86400 * 90) },
                            set: { endDate = $0 }
                        ), displayedComponents: .date)
                    }
                } header: {
                    Text("Timing")
                }

                if isEditing {
                    Section {
                        Picker("Status", selection: $status) {
                            ForEach(ObjectiveStatus.allCases, id: \.self) { s in
                                Label(s.displayName, systemImage: s.icon).tag(s)
                            }
                        }
                        .pickerStyle(.menu)
                    } header: {
                        Text("Status")
                    }
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)

            Divider()

            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(.bordered)

                Spacer()

                Button(isEditing ? "Save" : "Create") {
                    save()
                }
                .buttonStyle(.borderedProminent)
                .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding()
        }
        .frame(width: 450, height: 480)
        .onAppear {
            if let obj = objective {
                title = obj.title
                description = obj.description ?? ""
                timeFrame = obj.timeFrame ?? ""
                startDate = obj.startDate
                endDate = obj.endDate
                status = obj.status
                hasDateRange = obj.startDate != nil || obj.endDate != nil
            }
        }
    }

    private func save() {
        var obj = objective ?? Objective(projectId: projectId, title: "")

        obj.title = title.trimmingCharacters(in: .whitespaces)
        obj.description = description.isEmpty ? nil : description
        obj.timeFrame = timeFrame.isEmpty ? nil : timeFrame
        obj.startDate = hasDateRange ? startDate : nil
        obj.endDate = hasDateRange ? endDate : nil
        obj.status = status

        onSave(obj)
        dismiss()
    }
}

#Preview {
    ObjectiveEditorSheet(projectId: 1) { _ in }
}
