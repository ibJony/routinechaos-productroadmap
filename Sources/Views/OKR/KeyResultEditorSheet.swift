import SwiftUI

struct KeyResultEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let objectiveId: Int64
    let keyResult: KeyResult?
    let onSave: (KeyResult) -> Void

    @State private var title = ""
    @State private var targetValue: Double = 100
    @State private var currentValue: Double = 0
    @State private var unitOfMeasure = "%"
    @State private var measurementType: MeasurementType = .increase
    @State private var status: KeyResultStatus = .onTrack

    var isEditing: Bool { keyResult != nil }

    init(objectiveId: Int64, onSave: @escaping (KeyResult) -> Void) {
        self.objectiveId = objectiveId
        self.keyResult = nil
        self.onSave = onSave
    }

    init(keyResult: KeyResult, onSave: @escaping (KeyResult) -> Void) {
        self.objectiveId = keyResult.objectiveId
        self.keyResult = keyResult
        self.onSave = onSave
    }

    private let commonUnits = ["%", "users", "$", "count", "NPS", "hours", "days"]

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text(isEditing ? "Edit Key Result" : "New Key Result")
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
                    TextField("Key Result Title", text: $title)
                        .textFieldStyle(.roundedBorder)

                    Text("Example: \"Increase monthly active users to 10,000\"")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("Description")
                }

                Section {
                    Picker("Direction", selection: $measurementType) {
                        ForEach(MeasurementType.allCases, id: \.self) { type in
                            Label(type.displayName, systemImage: type.icon).tag(type)
                        }
                    }
                    .pickerStyle(.menu)

                    HStack {
                        Text("Target:")
                        TextField("Target", value: $targetValue, format: .number)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 100)

                        Picker("Unit", selection: $unitOfMeasure) {
                            ForEach(commonUnits, id: \.self) { unit in
                                Text(unit).tag(unit)
                            }
                            Text("Custom...").tag("custom")
                        }
                        .pickerStyle(.menu)
                        .frame(width: 100)
                    }

                    if unitOfMeasure == "custom" {
                        TextField("Custom Unit", text: $unitOfMeasure)
                            .textFieldStyle(.roundedBorder)
                    }
                } header: {
                    Text("Target")
                }

                if isEditing {
                    Section {
                        HStack {
                            Text("Current:")
                            TextField("Current", value: $currentValue, format: .number)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 100)
                            Text(unitOfMeasure)
                        }

                        Slider(value: $currentValue, in: 0...targetValue * 1.2) {
                            Text("Progress")
                        }

                        HStack {
                            Text("Progress: \(Int(progressPercentage))%")
                            Spacer()
                            ProgressView(value: progressPercentage / 100)
                                .frame(width: 100)
                        }

                        Picker("Status", selection: $status) {
                            ForEach(KeyResultStatus.allCases, id: \.self) { s in
                                Label(s.displayName, systemImage: s.icon).tag(s)
                            }
                        }
                        .pickerStyle(.menu)
                    } header: {
                        Text("Progress")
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
                .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty || targetValue <= 0)
            }
            .padding()
        }
        .frame(width: 450, height: isEditing ? 550 : 400)
        .onAppear {
            if let kr = keyResult {
                title = kr.title
                targetValue = kr.targetValue
                currentValue = kr.currentValue
                unitOfMeasure = kr.unitOfMeasure ?? "%"
                measurementType = kr.measurementType
                status = kr.status
            }
        }
    }

    private var progressPercentage: Double {
        guard targetValue != 0 else { return 0 }
        return min(100, (currentValue / targetValue) * 100)
    }

    private func save() {
        var kr = keyResult ?? KeyResult(objectiveId: objectiveId, title: "", targetValue: 0)

        kr.title = title.trimmingCharacters(in: .whitespaces)
        kr.targetValue = targetValue
        kr.currentValue = currentValue
        kr.unitOfMeasure = unitOfMeasure == "custom" ? nil : unitOfMeasure
        kr.measurementType = measurementType
        kr.status = status

        onSave(kr)
        dismiss()
    }
}

#Preview {
    KeyResultEditorSheet(objectiveId: 1) { _ in }
}
