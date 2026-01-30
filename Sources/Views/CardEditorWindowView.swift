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
    @State private var selectedProjectId: Int64?
    @State private var showDeleteConfirmation = false
    @State private var titleIsFocused = false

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

                    // Project selector (for transferring cards)
                    if !isNewCard && roadmapStore.projects.count > 1 {
                        FormField(label: "Project") {
                            Picker("Project", selection: $selectedProjectId) {
                                ForEach(roadmapStore.projects) { project in
                                    HStack {
                                        Circle()
                                            .fill(Color(hex: project.colorHex))
                                            .frame(width: 8, height: 8)
                                        Text(project.name)
                                    }
                                    .tag(project.id as Int64?)
                                }
                            }
                            .pickerStyle(.menu)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }

                    // Title - using native NSTextField wrapper for reliable keyboard input
                    FormField(label: "Title") {
                        NativeTextField(text: $title, placeholder: "Enter title", isFocused: $titleIsFocused)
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

                    // OKR Links (for non-idea, non-compost cards)
                    if !isNewCard,
                       let cardId = card.id,
                       let projectId = card.projectId ?? roadmapStore.selectedProject?.id,
                       selectedStage.isRoadmapStage {
                        Divider()
                            .padding(.vertical, 8)

                        CardOKRLinkView(cardId: cardId, projectId: projectId)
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
            // Focus the title field after a brief delay to ensure the view is ready
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                titleIsFocused = true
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
        selectedProjectId = card.projectId ?? roadmapStore.selectedProject?.id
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

        // Check if card is being transferred to another project
        if !isNewCard,
           let newProjectId = selectedProjectId,
           newProjectId != card.projectId,
           let targetProject = roadmapStore.projects.first(where: { $0.id == newProjectId }) {
            roadmapStore.transferCard(updatedCard, to: targetProject)
        } else {
            roadmapStore.saveCard(updatedCard)
        }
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
    var isFocused: Binding<Bool>?

    init(text: Binding<String>, placeholder: String, isFocused: Binding<Bool>? = nil) {
        self._text = text
        self.placeholder = placeholder
        self.isFocused = isFocused
    }

    var body: some View {
        NativeTextFieldRepresentable(text: $text, placeholder: placeholder, isFocused: isFocused)
            .background(Color(NSColor.textBackgroundColor))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color(NSColor.separatorColor), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

struct NativeTextFieldRepresentable: NSViewRepresentable {
    @Binding var text: String
    var placeholder: String
    var isFocused: Binding<Bool>?

    func makeNSView(context: Context) -> NSTextField {
        let textField = NSTextField()
        textField.delegate = context.coordinator
        textField.placeholderString = placeholder
        textField.font = NSFont.systemFont(ofSize: 14)
        textField.bezelStyle = .squareBezel
        textField.isBordered = false
        textField.focusRingType = .none
        textField.backgroundColor = .textBackgroundColor
        textField.textColor = .labelColor
        context.coordinator.textField = textField
        return textField
    }

    func updateNSView(_ nsView: NSTextField, context: Context) {
        if nsView.stringValue != text {
            nsView.stringValue = text
        }
        // Handle focus changes
        if let isFocused = isFocused?.wrappedValue, isFocused {
            DispatchQueue.main.async {
                if nsView.window?.firstResponder != nsView.currentEditor() {
                    nsView.window?.makeFirstResponder(nsView)
                }
            }
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: NativeTextFieldRepresentable
        weak var textField: NSTextField?

        init(_ parent: NativeTextFieldRepresentable) {
            self.parent = parent
        }

        func controlTextDidChange(_ obj: Notification) {
            guard let textField = obj.object as? NSTextField else { return }
            parent.text = textField.stringValue
        }

        func controlTextDidBeginEditing(_ notification: Notification) {
            parent.isFocused?.wrappedValue = true
        }

        func controlTextDidEndEditing(_ notification: Notification) {
            parent.isFocused?.wrappedValue = false
        }
    }
}

// MARK: - Native NSTextView Wrapper (for multi-line text)

struct NativeTextView: View {
    @Binding var text: String
    var placeholder: String
    var isFocused: Binding<Bool>?

    init(text: Binding<String>, placeholder: String, isFocused: Binding<Bool>? = nil) {
        self._text = text
        self.placeholder = placeholder
        self.isFocused = isFocused
    }

    var body: some View {
        NativeTextViewRepresentable(text: $text, placeholder: placeholder, isFocused: isFocused)
            .background(Color(NSColor.textBackgroundColor))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color(NSColor.separatorColor), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

struct NativeTextViewRepresentable: NSViewRepresentable {
    @Binding var text: String
    var placeholder: String
    var isFocused: Binding<Bool>?

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        scrollView.drawsBackground = true
        scrollView.backgroundColor = .textBackgroundColor

        let textView = PlaceholderTextView()
        textView.placeholderString = placeholder
        textView.delegate = context.coordinator
        textView.font = NSFont.systemFont(ofSize: 14)
        textView.isRichText = false
        textView.allowsUndo = true
        textView.backgroundColor = .textBackgroundColor
        textView.drawsBackground = true
        textView.textColor = .labelColor
        textView.insertionPointColor = .labelColor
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
        // Handle focus changes
        if let isFocused = isFocused?.wrappedValue, isFocused {
            DispatchQueue.main.async {
                if nsView.window?.firstResponder != textView {
                    nsView.window?.makeFirstResponder(textView)
                }
            }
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

        func textDidBeginEditing(_ notification: Notification) {
            parent.isFocused?.wrappedValue = true
        }

        func textDidEndEditing(_ notification: Notification) {
            parent.isFocused?.wrappedValue = false
        }
    }
}

// NSTextView subclass with placeholder support
class PlaceholderTextView: NSTextView {
    var placeholderString: String = "" {
        didSet { needsDisplay = true }
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        if string.isEmpty && !placeholderString.isEmpty {
            let attrs: [NSAttributedString.Key: Any] = [
                .foregroundColor: NSColor.placeholderTextColor,
                .font: font ?? NSFont.systemFont(ofSize: 14)
            ]
            let inset = textContainerInset
            let rect = NSRect(x: inset.width + 5, y: inset.height, width: bounds.width - inset.width * 2, height: bounds.height - inset.height * 2)
            placeholderString.draw(in: rect, withAttributes: attrs)
        }
    }

    override func didChangeText() {
        super.didChangeText()
        needsDisplay = true
    }
}

#Preview {
    CardEditorWindowView(card: Card(stage: .exploration, title: "Test Card"))
        .environmentObject(RoadmapStore())
}
