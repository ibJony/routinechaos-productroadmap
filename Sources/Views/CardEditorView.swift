import SwiftUI
import AppKit

struct CardEditorView: View {
    @EnvironmentObject var roadmapStore: RoadmapStore
    @Environment(\.dismiss) var dismiss

    @State var card: Card
    @State private var showDeleteConfirmation = false

    // Local copies for editing
    @State private var title: String = ""
    @State private var ideaDescription: String = ""
    @State private var ideaContext: String = ""
    @State private var problemDefinition: String = ""
    @State private var valueExplanation: String = ""
    @State private var successMetrics: String = ""
    @State private var possibleSolutions: String = ""
    @State private var solutionRequirements: String = ""
    @State private var compostReason: String = ""
    @State private var lessonsLearned: String = ""
    @State private var selectedStage: CardStage = .ideas

    var isNewCard: Bool {
        card.id == nil
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text(isNewCard ? "New \(selectedStage.displayName) Card" : "Edit Card")
                    .font(.system(size: 20, weight: .bold))

                Spacer()

                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.escape, modifiers: [])
            }
            .padding(24)
            .background(.bar)

            // Form content
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Stage selector
                    FormField(label: "Stage/Category") {
                        Picker("Stage", selection: $selectedStage) {
                            ForEach(CardStage.allCases) { stage in
                                Text(stage.displayName).tag(stage)
                            }
                        }
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    // Title
                    FormField(label: "Title") {
                        TextField("Enter title", text: $title)
                            .textFieldStyle(.roundedBorder)
                            .font(.system(size: 14))
                    }

                    // Stage-specific fields
                    switch selectedStage {
                    case .ideas:
                        ideasFields
                    case .exploration:
                        explorationFields
                    case .prototyping:
                        prototypingFields
                    case .production:
                        productionFields
                    case .compost:
                        compostFields
                    }
                }
                .padding(24)
            }

            // Footer buttons
            HStack(spacing: 12) {
                Button("Save") {
                    saveCard()
                }
                .buttonStyle(.borderedProminent)
                .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                .keyboardShortcut(.return, modifiers: .command)

                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(.bordered)

                Spacer()

                if !isNewCard {
                    Button("Delete", role: .destructive) {
                        showDeleteConfirmation = true
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding(24)
            .background(.bar)
        }
        .frame(width: 700, height: 600)
        .background(Color(NSColor.windowBackgroundColor))
        .onAppear {
            loadCard()
            // Make window key to accept keyboard input
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                NSApp.keyWindow?.makeKey()
            }
        }
        .alert("Delete Card?", isPresented: $showDeleteConfirmation) {
            Button("Delete", role: .destructive) {
                roadmapStore.deleteSelectedCard()
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure you want to delete \"\(title)\"? This action cannot be undone.")
        }
    }

    private func loadCard() {
        title = card.title
        selectedStage = card.stage
        ideaDescription = card.ideaDescription ?? ""
        ideaContext = card.ideaContext ?? ""
        problemDefinition = card.problemDefinition ?? ""
        valueExplanation = card.valueExplanation ?? ""
        successMetrics = card.successMetrics ?? ""
        possibleSolutions = card.possibleSolutions ?? ""
        solutionRequirements = card.solutionRequirements ?? ""
        compostReason = card.compostReason ?? ""
        lessonsLearned = card.lessonsLearned ?? ""
    }

    private func saveCard() {
        var updatedCard = card
        updatedCard.title = title
        updatedCard.stage = selectedStage
        updatedCard.ideaDescription = ideaDescription.isEmpty ? nil : ideaDescription
        updatedCard.ideaContext = ideaContext.isEmpty ? nil : ideaContext
        updatedCard.problemDefinition = problemDefinition.isEmpty ? nil : problemDefinition
        updatedCard.valueExplanation = valueExplanation.isEmpty ? nil : valueExplanation
        updatedCard.successMetrics = successMetrics.isEmpty ? nil : successMetrics
        updatedCard.possibleSolutions = possibleSolutions.isEmpty ? nil : possibleSolutions
        updatedCard.solutionRequirements = solutionRequirements.isEmpty ? nil : solutionRequirements
        updatedCard.compostReason = compostReason.isEmpty ? nil : compostReason
        updatedCard.lessonsLearned = lessonsLearned.isEmpty ? nil : lessonsLearned

        roadmapStore.saveCard(updatedCard)
        dismiss()
    }

    // MARK: - Stage-specific fields

    private var ideasFields: some View {
        Group {
            FormField(label: "Idea Description") {
                StyledTextEditor(text: $ideaDescription)
                    .frame(height: 100)
            }

            FormField(label: "Context (optional)") {
                StyledTextEditor(text: $ideaContext)
                    .frame(height: 80)
            }
        }
    }

    private var explorationFields: some View {
        Group {
            FormField(label: "Problem Definition") {
                StyledTextEditor(text: $problemDefinition)
                    .frame(height: 100)
            }

            FormField(label: "Value Explanation") {
                StyledTextEditor(text: $valueExplanation)
                    .frame(height: 100)
            }
        }
    }

    private var prototypingFields: some View {
        Group {
            FormField(label: "Problem Definition") {
                StyledTextEditor(text: $problemDefinition)
                    .frame(height: 100)
            }

            FormField(label: "Value Explanation") {
                StyledTextEditor(text: $valueExplanation)
                    .frame(height: 100)
            }

            FormField(label: "Success Metrics") {
                StyledTextEditor(text: $successMetrics)
                    .frame(height: 80)
            }

            FormField(label: "Possible Solutions") {
                StyledTextEditor(text: $possibleSolutions)
                    .frame(height: 80)
            }
        }
    }

    private var productionFields: some View {
        Group {
            FormField(label: "Problem Definition") {
                StyledTextEditor(text: $problemDefinition)
                    .frame(height: 100)
            }

            FormField(label: "Value Explanation") {
                StyledTextEditor(text: $valueExplanation)
                    .frame(height: 100)
            }

            FormField(label: "Success Metrics") {
                StyledTextEditor(text: $successMetrics)
                    .frame(height: 80)
            }

            FormField(label: "Solution Requirements") {
                StyledTextEditor(text: $solutionRequirements)
                    .frame(height: 80)
            }
        }
    }

    private var compostFields: some View {
        Group {
            FormField(label: "Previous Problem Definition") {
                StyledTextEditor(text: $problemDefinition)
                    .frame(height: 80)
            }

            FormField(label: "Reason for Composting") {
                StyledTextEditor(text: $compostReason)
                    .frame(height: 80)
            }

            FormField(label: "Lessons Learned") {
                StyledTextEditor(text: $lessonsLearned)
                    .frame(height: 80)
            }
        }
    }
}

// MARK: - Styled TextEditor

struct StyledTextEditor: View {
    @Binding var text: String

    var body: some View {
        TextEditor(text: $text)
            .font(.system(size: 14))
            .scrollContentBackground(.hidden)
            .background(Color(NSColor.textBackgroundColor))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color(NSColor.separatorColor), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

struct FormField<Content: View>: View {
    let label: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.primary)

            content
        }
    }
}

// Legacy button styles for compatibility (prefer native .bordered/.borderedProminent)
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.accentColor)
            .cornerRadius(6)
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.primary)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color(NSColor.controlColor))
            .cornerRadius(6)
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

struct DangerButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.red)
            .cornerRadius(6)
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

#Preview {
    CardEditorView(card: Card(stage: .exploration, title: "Test Card"))
        .environmentObject(RoadmapStore())
}
