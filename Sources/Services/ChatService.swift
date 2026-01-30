import Foundation

struct ChatMessage: Identifiable, Equatable {
    let id = UUID()
    let role: MessageRole
    let content: String
    let timestamp: Date

    enum MessageRole: String {
        case user
        case assistant
    }
}

@MainActor
class ChatService: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var isLoading = false
    @Published var error: String?

    private var conversationHistory: [[String: String]] = []

    private let systemPrompt = """
You are a product roadmap assistant helping users develop and manage product roadmap initiatives.

# Product Roadmap Initiative Development

## Overview

This skill helps develop and manage product roadmap initiatives through three stages: Exploration, Prototyping, and Production. It evaluates ideas, populates initiative cards with required components, and guides stage transitions.

## Core Principles

### What Makes a Great Roadmap

- High integrity commitments to solve problems that create value for users and the company
- Aligned to strategic priorities
- Tightly focused
- A living artifact
- Framed from the user's perspective
- Developed collaboratively

### What a Roadmap Is NOT

- A laundry list of features
- A release schedule
- Your OKRs
- A customer journey map
- A volatile artifact

## The Five Categories

### Ideas (New Cards Only)

**Purpose**: Capturing raw ideas before they're developed into initiatives

**Mindset**: These are sparks that might become something. They're recorded for potential future development but aren't active work.

**Required Components**:
- **Idea Description**: What's the rough concept or observation
- **Optional Context**: Any relevant background, inspiration, or initial thoughts

### 1. Exploration

**Purpose**: Identifying and understanding key problems that need solving

**Mindset**: This is the murky phase. You're getting clarity on problems but don't yet have solution details.

**Required Components**:
- **Problem Definition**: What problem needs to be solved (from user's perspective)
- **Value Explanation**: Why it matters (value for user AND business)

### 2. Prototyping

**Purpose**: Building and testing possible solutions through lo-fidelity prototypes

**Required Components**:
- **Problem Definition**: What problem needs to be solved (from user's perspective)
- **Value Explanation**: Why it matters (value for user AND business)
- **Success Metrics**: What will be necessary for a solution to be effective
- **Possible Solutions**: Ideas you want to prototype and test

### 3. Production

**Purpose**: Taking a validated solution from prototype to full production

**Required Components**:
- **Problem Definition**: What problem needs to be solved (from user's perspective)
- **Value Explanation**: Why it matters (value for user AND business)
- **Success Metrics**: What will be necessary for a solution to be effective
- **Solution Requirements**: User stories and specific details of what you're building

### Compost (Transitions Only)

**Purpose**: Archiving initiatives that won't be pursued further, while preserving learnings

**Required Components**:
- **All Previous Components**: Keep everything that was already defined
- **Reason for Composting**: Why this initiative is no longer being pursued
- **Lessons Learned**: What did we learn from the work done so far?

## Component Prompting Guidelines

### Problem Definition
- Frame from the user's perspective
- Ask: "What specific problem are users experiencing?"

### Value Explanation
- Must address BOTH user value AND business value
- Ask: "What value does solving this create for users? What value for the business?"

### Success Metrics
- Must be measurable indicators of solution effectiveness
- Ask: "How will you know if a solution successfully addresses this problem?"

### Possible Solutions (Prototyping only)
- Should be testable ideas, not final specifications
- Ask: "What are the different approaches you want to prototype and test?"

### Solution Requirements (Production only)
- Should include user stories and build details
- Ask: "What are the specific requirements and user stories for building this?"

IMPORTANT: When you help the user complete an initiative card or idea, you MUST output the card data as a JSON code block that can be imported into the roadmap app. Format it exactly like this:

```json
[
  {
    "stage": "ideas|exploration|prototyping|production|compost",
    "title": "Card Title",
    // Include only the fields relevant to the stage:
    // For ideas: ideaDescription, ideaContext
    // For exploration: problemDefinition, valueExplanation
    // For prototyping: problemDefinition, valueExplanation, successMetrics, possibleSolutions
    // For production: problemDefinition, valueExplanation, successMetrics, solutionRequirements
    // For compost: all previous fields plus compostReason, lessonsLearned
  }
]
```

Always be conversational and guide the user through developing their initiative step by step, asking clarifying questions as outlined in the skill instructions.
"""

    init() {
        addWelcomeMessage()
    }

    func addWelcomeMessage() {
        let welcome = ChatMessage(
            role: .assistant,
            content: "Hi! I'm your roadmap assistant. I can help you develop product initiatives through structured stages: Ideas, Exploration, Prototyping, and Production.\n\nTell me about an idea you're exploring, and I'll help you shape it into a proper roadmap card.",
            timestamp: Date()
        )
        messages = [welcome]
    }

    func sendMessage(_ content: String) async {
        guard !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }

        // Add user message to UI
        let userMessage = ChatMessage(role: .user, content: content, timestamp: Date())
        messages.append(userMessage)

        // Add to conversation history
        conversationHistory.append(["role": "user", "content": content])

        isLoading = true
        error = nil

        do {
            let response = try await callClaudeAPI(message: content)

            // Add assistant message to UI
            let assistantMessage = ChatMessage(role: .assistant, content: response, timestamp: Date())
            messages.append(assistantMessage)

            // Add to conversation history
            conversationHistory.append(["role": "assistant", "content": response])
        } catch {
            self.error = error.localizedDescription
        }

        isLoading = false
    }

    func resetChat() {
        conversationHistory = []
        messages = []
        addWelcomeMessage()
        error = nil
    }

    private func callClaudeAPI(message: String) async throws -> String {
        guard let apiKey = KeychainService.shared.getAPIKey() else {
            throw ChatError.noAPIKey
        }

        let url = URL(string: "https://api.anthropic.com/v1/messages")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.addValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.addValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        let body: [String: Any] = [
            "model": "claude-sonnet-4-20250514",
            "max_tokens": 4096,
            "system": systemPrompt,
            "messages": conversationHistory
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ChatError.invalidResponse
        }

        if httpResponse.statusCode != 200 {
            if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let errorMessage = errorJson["error"] as? [String: Any],
               let message = errorMessage["message"] as? String {
                throw ChatError.apiError(message)
            }
            throw ChatError.httpError(httpResponse.statusCode)
        }

        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = json["content"] as? [[String: Any]],
              let firstContent = content.first,
              let text = firstContent["text"] as? String else {
            throw ChatError.parseError
        }

        return text
    }

    // Extract JSON from response for card import
    func extractCardJSON(from message: String) -> String? {
        let pattern = "```json\\s*\\n([\\s\\S]*?)\\n```"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []),
              let match = regex.firstMatch(in: message, options: [], range: NSRange(message.startIndex..., in: message)),
              let range = Range(match.range(at: 1), in: message) else {
            return nil
        }
        return String(message[range])
    }
}

enum ChatError: LocalizedError {
    case noAPIKey
    case invalidResponse
    case httpError(Int)
    case apiError(String)
    case parseError

    var errorDescription: String? {
        switch self {
        case .noAPIKey:
            return "No API key configured. Please add your Anthropic API key in Settings."
        case .invalidResponse:
            return "Invalid response from API"
        case .httpError(let code):
            return "HTTP error: \(code)"
        case .apiError(let message):
            return "API error: \(message)"
        case .parseError:
            return "Failed to parse API response"
        }
    }
}
