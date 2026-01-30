import SwiftUI

struct RoadmapView: View {
    @EnvironmentObject var roadmapStore: RoadmapStore

    var body: some View {
        HStack(alignment: .top, spacing: 24) {
            RoadmapColumnView(stage: .exploration, title: "Exploration")
            RoadmapColumnView(stage: .prototyping, title: "Prototyping")
            RoadmapColumnView(stage: .production, title: "Production")
        }
        .padding(24)
    }
}

struct RoadmapColumnView: View {
    @EnvironmentObject var roadmapStore: RoadmapStore
    let stage: CardStage
    let title: String

    @State private var isTargeted = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Column header
            HStack(spacing: 10) {
                // Icon with colored background
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Theme.stageColor(for: stage).opacity(0.15))
                        .frame(width: 32, height: 32)

                    Image(systemName: stage.iconName)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Theme.stageColor(for: stage))
                }

                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(Color(NSColor.labelColor))

                Spacer()

                // Count badge
                Text("\(roadmapStore.cards(for: stage).count)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Theme.stageColor(for: stage))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Theme.stageColor(for: stage).opacity(0.12), in: Capsule())
            }
            .padding(.bottom, 16)

            // Cards container
            ScrollView {
                LazyVStack(spacing: 10) {
                    let stageCards = roadmapStore.cards(for: stage)

                    if stageCards.isEmpty {
                        emptyState
                    } else {
                        ForEach(stageCards) { card in
                            CardView(card: card)
                                .onDrag {
                                    NSItemProvider(object: String(card.id ?? 0) as NSString)
                                }
                                .onDrop(of: [.text], delegate: CardDropDelegate(
                                    card: card,
                                    roadmapStore: roadmapStore,
                                    targetStage: stage
                                ))
                        }
                    }
                }
                .padding(.vertical, 4)
            }
            .frame(minHeight: 200)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isTargeted ? Theme.stageColor(for: stage).opacity(0.1) : Color.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(
                                isTargeted ? Theme.stageColor(for: stage) : Color.clear,
                                style: StrokeStyle(lineWidth: 2, dash: [5])
                            )
                    )
            )
            .onDrop(of: [.text], delegate: ColumnDropDelegate(
                roadmapStore: roadmapStore,
                targetStage: stage,
                isTargeted: $isTargeted
            ))

            // Add button - native style
            Button {
                roadmapStore.addCard(to: stage)
            } label: {
                Label("Add Initiative", systemImage: "plus")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .padding(.top, 12)
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor).opacity(0.5))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color(NSColor.separatorColor).opacity(0.3), lineWidth: 1)
        )
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: stage.iconName)
                .font(.largeTitle)
                .foregroundStyle(.tertiary)
            Text("No initiatives yet")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

struct CardDropDelegate: DropDelegate {
    let card: Card
    let roadmapStore: RoadmapStore
    let targetStage: CardStage

    func performDrop(info: DropInfo) -> Bool {
        return true
    }

    func dropEntered(info: DropInfo) {
        guard let itemProvider = info.itemProviders(for: [.text]).first else { return }

        itemProvider.loadObject(ofClass: NSString.self) { string, _ in
            guard let idString = string as? String,
                  let draggedId = Int64(idString),
                  let draggedCard = roadmapStore.cards.first(where: { $0.id == draggedId }),
                  draggedCard.id != card.id else { return }

            DispatchQueue.main.async {
                if draggedCard.stage != targetStage {
                    // Move to new stage
                    var updatedCard = draggedCard
                    updatedCard.stage = targetStage
                    roadmapStore.updateCard(updatedCard)
                }
                roadmapStore.reorderCard(draggedCard, before: card)
            }
        }
    }
}

struct ColumnDropDelegate: DropDelegate {
    let roadmapStore: RoadmapStore
    let targetStage: CardStage
    @Binding var isTargeted: Bool

    func performDrop(info: DropInfo) -> Bool {
        isTargeted = false

        guard let itemProvider = info.itemProviders(for: [.text]).first else { return false }

        itemProvider.loadObject(ofClass: NSString.self) { string, _ in
            guard let idString = string as? String,
                  let draggedId = Int64(idString),
                  let draggedCard = roadmapStore.cards.first(where: { $0.id == draggedId }) else { return }

            DispatchQueue.main.async {
                if draggedCard.stage != targetStage {
                    roadmapStore.moveCard(draggedCard, to: targetStage)
                }
            }
        }

        return true
    }

    func dropEntered(info: DropInfo) {
        isTargeted = true
    }

    func dropExited(info: DropInfo) {
        isTargeted = false
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        return DropProposal(operation: .move)
    }
}

#Preview {
    RoadmapView()
        .environmentObject(RoadmapStore())
}
