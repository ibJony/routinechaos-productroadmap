import SwiftUI
import AppKit

struct CardEditorWindowView: View {
    @EnvironmentObject var roadmapStore: RoadmapStore
    @Environment(\.dismiss) var dismiss

    let card: Card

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
    @State private var showDeleteConfirmation = false

    var isNewCard: Bool {
        card.id == nil
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text(isNewCard ? "New \(selectedStage.displayName) Card" : "Edit Card")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(.white)

                Spacer()

                Button(action: { dismiss() }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 32, height: 32)
                        .background(Color.white.opacity(0.2))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.escape, modifiers: [])
            }
            .padding(24)
            .background(Theme.richPlum)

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

                    // Title - using native NSTextField wrapper for reliable keyboard input
                    FormField(label: "Title") {
                        NativeTextField(text: $title, placeholder: "Enter title")
                            .frame(height: 28)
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
                .buttonStyle(PrimaryButtonStyle())
                .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                .keyboardShortcut(.return, modifiers: .command)

                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(SecondaryButtonStyle())

                Spacer()

                if !isNewCard {
                    Button("Delete") {
                        showDeleteConfirmation = true
                    }
                    .buttonStyle(DangerButtonStyle())
                }
            }
            .padding(24)
            .background(Color(hex: "F8F9FA"))
        }
        .frame(width: 700, height: 600)
        .background(Color.white)
        .onAppear {
            loadCard()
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
                NativeTextView(text: $ideaDescription, placeholder: "Describe your idea...")
                    .frame(height: 100)
            }

            FormField(label: "Context (optional)") {
                NativeTextView(text: $ideaContext, placeholder: "Any relevant context...")
                    .frame(height: 80)
            }
        }
    }

    private var explorationFields: some View {
        Group {
            FormField(label: "Problem Definition") {
                NativeTextView(text: $problemDefinition, placeholder: "What problem does this solve?")
                    .frame(height: 100)
            }

            FormField(label: "Value Explanation") {
                NativeTextView(text: $valueExplanation, placeholder: "What value does this provide?")
                    .frame(height: 100)
            }
        }
    }

    private var prototypingFields: some View {
        Group {
            FormField(label: "Problem Definition") {
                NativeTextView(text: $problemDefinition, placeholder: "What problem does this solve?")
                    .frame(height: 100)
            }

            FormField(label: "Value Explanation") {
                NativeTextView(text: $valueExplanation, placeholder: "What value does this provide?")
                    .frame(height: 100)
            }

            FormField(label: "Success Metrics") {
                NativeTextView(text: $successMetrics, placeholder: "How will we measure success?")
                    .frame(height: 80)
            }

            FormField(label: "Possible Solutions") {
                NativeTextView(text: $possibleSolutions, placeholder: "What solutions are being considered?")
                    .frame(height: 80)
            }
        }
    }

    private var productionFields: some View {
        Group {
            FormField(label: "Problem Definition") {
                NativeTextView(text: $problemDefinition, placeholder: "What problem does this solve?")
                    .frame(height: 100)
            }

            FormField(label: "Value Explanation") {
                NativeTextView(text: $valueExplanation, placeholder: "What value does this provide?")
                    .frame(height: 100)
            }

            FormField(label: "Success Metrics") {
                NativeTextView(text: $successMetrics, placeholder: "How will we measure success?")
                    .frame(height: 80)
            }

            FormField(label: "Solution Requirements") {
                NativeTextView(text: $solutionRequirements, placeholder: "What are the requirements?")
                    .frame(height: 80)
            }
        }
    }

    private var compostFields: some View {
        Group {
            FormField(label: "Previous Problem Definition") {
                NativeTextView(text: $problemDefinition, placeholder: "What was the original problem?")
                    .frame(height: 80)
            }

            FormField(label: "Reason for Composting") {
                NativeTextView(text: $compostReason, placeholder: "Why was this composted?")
                    .frame(height: 80)
            }

            FormField(label: "Lessons Learned") {
                NativeTextView(text: $lessonsLearned, placeholder: "What did we learn?")
                    .frame(height: 80)
            }
        }
    }
}

// MARK: - Native NSTextField Wrapper

struct NativeTextField: View {
    @Binding var text: String
    var placeholder: String

    var body: some View {
        NativeTextFieldRepresentable(text: $text, placeholder: placeholder)
            .background(Color.white)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Theme.richPlum, lineWidth: 2)
            )
            .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

struct NativeTextFieldRepresentable: NSViewRepresentable {
    @Binding var text: String
    var placeholder: String

    func makeNSView(context: Context) -> NSTextField {
        let textField = NSTextField()
        textField.delegate = context.coordinator
        textField.placeholderString = placeholder
        textField.font = NSFont.systemFont(ofSize: 14)
        textField.bezelStyle = .squareBezel
        textField.isBordered = false
        textField.focusRingType = .none
        textField.backgroundColor = .white
        textField.textColor = .black
        return textField
    }

    func updateNSView(_ nsView: NSTextField, context: Context) {
        if nsView.stringValue != text {
            nsView.stringValue = text
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: NativeTextFieldRepresentable

        init(_ parent: NativeTextFieldRepresentable) {
            self.parent = parent
        }

        func controlTextDidChange(_ obj: Notification) {
            guard let textField = obj.object as? NSTextField else { return }
            parent.text = textField.stringValue
        }
    }
}

// MARK: - Native NSTextView Wrapper (for multi-line text)

struct NativeTextView: View {
    @Binding var text: String
    var placeholder: String

    var body: some View {
        NativeTextViewRepresentable(text: $text, placeholder: placeholder)
            .background(Color.white)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Theme.richPlum, lineWidth: 2)
            )
            .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

struct NativeTextViewRepresentable: NSViewRepresentable {
    @Binding var text: String
    var placeholder: String

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        scrollView.drawsBackground = true
        scrollView.backgroundColor = .white

        let textView = NSTextView()
        textView.delegate = context.coordinator
        textView.font = NSFont.systemFont(ofSize: 14)
        textView.isRichText = false
        textView.allowsUndo = true
        textView.backgroundColor = .white
        textView.drawsBackground = true
        textView.textColor = .black
        textView.insertionPointColor = .black
        textView.isEditable = true
        textView.isSelectable = true
        textView.textContainerInset = NSSize(width: 8, height: 8)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.textContainer?.containerSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.textContainer?.widthTracksTextView = true
        textView.string = text

        scrollView.documentView = textView

        context.coordinator.textView = textView

        return scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        guard let textView = nsView.documentView as? NSTextView else { return }
        if textView.string != text {
            textView.string = text
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, NSTextViewDelegate {
        var parent: NativeTextViewRepresentable
        weak var textView: NSTextView?

        init(_ parent: NativeTextViewRepresentable) {
            self.parent = parent
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            parent.text = textView.string
        }
    }
}

#Preview {
    CardEditorWindowView(card: Card(stage: .exploration, title: "Test Card"))
        .environmentObject(RoadmapStore())
}
