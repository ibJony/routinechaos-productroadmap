import SwiftUI
import AppKit

struct ChatPanelView: View {
    @EnvironmentObject var chatService: ChatService
    @EnvironmentObject var roadmapStore: RoadmapStore
    @Binding var isShowing: Bool

    @State private var inputText = ""

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("AI Roadmap Assistant")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white)

                Spacer()

                HStack(spacing: 8) {
                    Button(action: { chatService.resetChat() }) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .buttonStyle(ChatHeaderButtonStyle())
                    .help("New conversation")

                    Button(action: { withAnimation(.spring()) { isShowing = false } }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                    }
                    .buttonStyle(ChatHeaderButtonStyle())
                    .help("Close")
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(Theme.richPlum)

            // Messages
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(chatService.messages) { message in
                            ChatMessageView(message: message, onImport: importCard)
                                .id(message.id)
                        }

                        if chatService.isLoading {
                            TypingIndicator()
                        }
                    }
                    .padding(16)
                }
                .onChange(of: chatService.messages.count) { _, _ in
                    if let lastMessage = chatService.messages.last {
                        withAnimation {
                            proxy.scrollTo(lastMessage.id, anchor: .bottom)
                        }
                    }
                }
            }

            // Error message
            if let error = chatService.error {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text(error)
                        .font(.system(size: 12))
                        .foregroundColor(Theme.textSecondary)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.orange.opacity(0.1))
            }

            // Input area
            HStack(alignment: .bottom, spacing: 12) {
                TextEditor(text: $inputText)
                    .font(.system(size: 14))
                    .frame(minHeight: 40, maxHeight: 120)
                    .scrollContentBackground(.hidden)
                    .background(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Theme.richPlum, lineWidth: 2)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                Button(action: sendMessage) {
                    Text("Send")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(chatService.isLoading || inputText.isEmpty ? Color.gray : Theme.richPlum)
                        .cornerRadius(8)
                }
                .buttonStyle(.plain)
                .disabled(chatService.isLoading || inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(16)
            .background(Color(hex: "F8F9FA"))
        }
        .background(Color.white)
        .shadow(color: Color.black.opacity(0.15), radius: 20, x: -4, y: 0)
    }

    private func sendMessage() {
        let message = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else { return }

        inputText = ""

        Task {
            await chatService.sendMessage(message)
        }
    }

    private func importCard(from json: String) {
        roadmapStore.importFromJSON(json)
    }
}

struct ChatMessageView: View {
    let message: ChatMessage
    let onImport: (String) -> Void

    @EnvironmentObject var chatService: ChatService

    var body: some View {
        HStack {
            if message.role == .user { Spacer() }

            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 8) {
                Text(attributedContent)
                    .font(.system(size: 14))
                    .padding(12)
                    .background(message.role == .user ? Theme.richPlum : Color(hex: "F1F5F9"))
                    .foregroundColor(message.role == .user ? .white : Theme.textPrimary)
                    .cornerRadius(12, corners: message.role == .user ? [.topLeft, .topRight, .bottomLeft] : [.topLeft, .topRight, .bottomRight])

                // Import button if JSON detected
                if message.role == .assistant, let json = chatService.extractCardJSON(from: message.content) {
                    Button(action: { onImport(json) }) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Add to Roadmap")
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Theme.positiveLight)
                        .cornerRadius(6)
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: 350, alignment: message.role == .user ? .trailing : .leading)

            if message.role == .assistant { Spacer() }
        }
    }

    private var attributedContent: AttributedString {
        // Simple markdown-like rendering
        var content = message.content

        // Remove JSON code blocks from display (they get the import button)
        let jsonPattern = "```json\\s*\\n[\\s\\S]*?\\n```"
        if let regex = try? NSRegularExpression(pattern: jsonPattern, options: []) {
            content = regex.stringByReplacingMatches(
                in: content,
                options: [],
                range: NSRange(content.startIndex..., in: content),
                withTemplate: "[Card data ready to import]"
            )
        }

        return AttributedString(content)
    }
}

struct TypingIndicator: View {
    @State private var animationAmount: CGFloat = 0

    var body: some View {
        HStack {
            HStack(spacing: 4) {
                ForEach(0..<3) { index in
                    Circle()
                        .fill(Theme.richPlum)
                        .frame(width: 8, height: 8)
                        .offset(y: animationAmount == CGFloat(index) ? -8 : 0)
                        .animation(
                            .easeInOut(duration: 0.3)
                                .repeatForever()
                                .delay(Double(index) * 0.15),
                            value: animationAmount
                        )
                }
            }
            .padding(12)
            .background(Color(hex: "F1F5F9"))
            .cornerRadius(12)

            Spacer()
        }
        .onAppear {
            animationAmount = 2
        }
    }
}

struct ChatHeaderButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(.white)
            .frame(width: 28, height: 28)
            .background(Color.white.opacity(configuration.isPressed ? 0.3 : 0.2))
            .cornerRadius(6)
    }
}

// Custom corner radius extension
extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = NSBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

extension NSBezierPath {
    convenience init(roundedRect rect: CGRect, byRoundingCorners corners: UIRectCorner, cornerRadii: CGSize) {
        self.init()

        let topLeft = corners.contains(.topLeft)
        let topRight = corners.contains(.topRight)
        let bottomLeft = corners.contains(.bottomLeft)
        let bottomRight = corners.contains(.bottomRight)

        let minX = rect.minX
        let minY = rect.minY
        let maxX = rect.maxX
        let maxY = rect.maxY

        // Start from top-left
        if topLeft {
            move(to: CGPoint(x: minX + cornerRadii.width, y: minY))
        } else {
            move(to: CGPoint(x: minX, y: minY))
        }

        // Top edge and top-right corner
        if topRight {
            line(to: CGPoint(x: maxX - cornerRadii.width, y: minY))
            curve(to: CGPoint(x: maxX, y: minY + cornerRadii.height),
                  controlPoint1: CGPoint(x: maxX, y: minY),
                  controlPoint2: CGPoint(x: maxX, y: minY + cornerRadii.height))
        } else {
            line(to: CGPoint(x: maxX, y: minY))
        }

        // Right edge and bottom-right corner
        if bottomRight {
            line(to: CGPoint(x: maxX, y: maxY - cornerRadii.height))
            curve(to: CGPoint(x: maxX - cornerRadii.width, y: maxY),
                  controlPoint1: CGPoint(x: maxX, y: maxY),
                  controlPoint2: CGPoint(x: maxX - cornerRadii.width, y: maxY))
        } else {
            line(to: CGPoint(x: maxX, y: maxY))
        }

        // Bottom edge and bottom-left corner
        if bottomLeft {
            line(to: CGPoint(x: minX + cornerRadii.width, y: maxY))
            curve(to: CGPoint(x: minX, y: maxY - cornerRadii.height),
                  controlPoint1: CGPoint(x: minX, y: maxY),
                  controlPoint2: CGPoint(x: minX, y: maxY - cornerRadii.height))
        } else {
            line(to: CGPoint(x: minX, y: maxY))
        }

        // Left edge and top-left corner
        if topLeft {
            line(to: CGPoint(x: minX, y: minY + cornerRadii.height))
            curve(to: CGPoint(x: minX + cornerRadii.width, y: minY),
                  controlPoint1: CGPoint(x: minX, y: minY),
                  controlPoint2: CGPoint(x: minX + cornerRadii.width, y: minY))
        } else {
            line(to: CGPoint(x: minX, y: minY))
        }

        close()
    }

    var cgPath: CGPath {
        let path = CGMutablePath()
        var points = [CGPoint](repeating: .zero, count: 3)

        for i in 0..<elementCount {
            let type = element(at: i, associatedPoints: &points)
            switch type {
            case .moveTo:
                path.move(to: points[0])
            case .lineTo:
                path.addLine(to: points[0])
            case .curveTo, .cubicCurveTo:
                path.addCurve(to: points[2], control1: points[0], control2: points[1])
            case .quadraticCurveTo:
                path.addQuadCurve(to: points[1], control: points[0])
            case .closePath:
                path.closeSubpath()
            @unknown default:
                break
            }
        }

        return path
    }
}

struct UIRectCorner: OptionSet {
    let rawValue: UInt

    static let topLeft = UIRectCorner(rawValue: 1 << 0)
    static let topRight = UIRectCorner(rawValue: 1 << 1)
    static let bottomLeft = UIRectCorner(rawValue: 1 << 2)
    static let bottomRight = UIRectCorner(rawValue: 1 << 3)
    static let allCorners: UIRectCorner = [.topLeft, .topRight, .bottomLeft, .bottomRight]
}

// MARK: - Native Chat Text Input

struct ChatTextInput: NSViewRepresentable {
    @Binding var text: String
    var onSubmit: () -> Void

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        scrollView.drawsBackground = false

        let textView = NSTextView()
        textView.delegate = context.coordinator
        textView.font = NSFont.systemFont(ofSize: 14)
        textView.isRichText = false
        textView.allowsUndo = true
        textView.backgroundColor = .white
        textView.drawsBackground = true
        textView.isEditable = true
        textView.isSelectable = true
        textView.textContainerInset = NSSize(width: 8, height: 8)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.textContainer?.containerSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.textContainer?.widthTracksTextView = true

        scrollView.documentView = textView
        scrollView.wantsLayer = true
        scrollView.layer?.borderWidth = 2
        scrollView.layer?.borderColor = NSColor(Theme.richPlum).cgColor
        scrollView.layer?.cornerRadius = 8
        scrollView.layer?.masksToBounds = true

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
        var parent: ChatTextInput

        init(_ parent: ChatTextInput) {
            self.parent = parent
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            parent.text = textView.string
        }

        func textView(_ textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
            if commandSelector == #selector(NSResponder.insertNewline(_:)) {
                if NSEvent.modifierFlags.contains(.shift) {
                    return false // Allow shift+enter for newline
                }
                parent.onSubmit()
                return true
            }
            return false
        }
    }
}

#Preview {
    ChatPanelView(isShowing: .constant(true))
        .frame(width: 450, height: 600)
        .environmentObject(ChatService())
        .environmentObject(RoadmapStore())
}
