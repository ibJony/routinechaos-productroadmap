import SwiftUI

struct CardView: View {
    @EnvironmentObject var roadmapStore: RoadmapStore
    let card: Card

    @State private var isHovering = false
    @State private var linkedKRCount = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Stage badge with color accent
            HStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Theme.stageColor(for: card.stage))
                    .frame(width: 4, height: 16)

                Text(card.stage.displayName)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(Theme.stageColor(for: card.stage))

                Spacer()

                // OKR indicator (moved to top right)
                if linkedKRCount > 0 {
                    HStack(spacing: 3) {
                        Image(systemName: "target")
                            .font(.system(size: 9))
                        Text("\(linkedKRCount)")
                            .font(.system(size: 10, weight: .medium))
                    }
                    .foregroundColor(Theme.stageColor(for: card.stage))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(Theme.stageColor(for: card.stage).opacity(0.15), in: Capsule())
                }
            }

            // Title
            Text(card.title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(Color(NSColor.labelColor))
                .lineLimit(2)

            // Preview text
            if !card.preview.isEmpty {
                Text(card.preview)
                    .font(.system(size: 12))
                    .foregroundColor(Color(NSColor.secondaryLabelColor))
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(NSColor.controlBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(
                    isHovering ? Theme.stageColor(for: card.stage).opacity(0.6) : Color(NSColor.separatorColor).opacity(0.5),
                    lineWidth: isHovering ? 1.5 : 1
                )
        )
        .shadow(color: Theme.cardShadowColor, radius: isHovering ? 6 : 3, y: isHovering ? 3 : 1)
        .scaleEffect(isHovering ? 1.01 : 1.0)
        .animation(.easeInOut(duration: 0.15), value: isHovering)
        .onHover { hovering in
            isHovering = hovering
        }
        .onTapGesture {
            roadmapStore.editCard(card)
        }
        .onAppear {
            // Load linked KR count
            if let cardId = card.id {
                linkedKRCount = (try? DatabaseService.shared.getLinkedKeyResults(forCard: cardId).count) ?? 0
            }
        }
        .contextMenu {
            Button {
                roadmapStore.editCard(card)
            } label: {
                Label("Edit", systemImage: "pencil")
            }

            Divider()

            Menu {
                ForEach(CardStage.allCases) { stage in
                    if stage != card.stage {
                        Button {
                            roadmapStore.moveCard(card, to: stage)
                        } label: {
                            Label(stage.displayName, systemImage: stage.iconName)
                        }
                    }
                }
            } label: {
                Label("Move to...", systemImage: "arrow.right.circle")
            }

            // Transfer to another project
            if roadmapStore.projects.count > 1 {
                Menu {
                    ForEach(roadmapStore.projects.filter { $0.id != card.projectId }) { project in
                        Button {
                            roadmapStore.transferCard(card, to: project)
                        } label: {
                            HStack {
                                Circle()
                                    .fill(Color(hex: project.colorHex))
                                    .frame(width: 8, height: 8)
                                Text(project.name)
                            }
                        }
                    }
                } label: {
                    Label("Transfer to Project...", systemImage: "folder.badge.plus")
                }
            }

            Divider()

            Button(role: .destructive) {
                roadmapStore.deleteCard(card)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}

// MARK: - Stage Icon Extension

extension CardStage {
    var iconName: String {
        switch self {
        case .ideas: return "lightbulb"
        case .exploration: return "magnifyingglass"
        case .prototyping: return "hammer"
        case .production: return "shippingbox"
        case .compost: return "leaf"
        }
    }
}

#Preview {
    VStack(spacing: 12) {
        CardView(card: Card(
            id: 1,
            stage: .exploration,
            title: "Test Initiative",
            problemDefinition: "Users struggle with X and need a better solution."
        ))
        .frame(width: 300)

        CardView(card: Card(
            id: 2,
            stage: .ideas,
            title: "New Idea",
            ideaDescription: "What if we built something awesome?"
        ))
        .frame(width: 300)
    }
    .padding()
    .background(Color(NSColor.windowBackgroundColor))
    .environmentObject(RoadmapStore())
}
