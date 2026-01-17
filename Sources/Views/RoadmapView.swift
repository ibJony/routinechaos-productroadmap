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
            Text(title)
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(Theme.textPrimary)
                .padding(.bottom, 16)
                .overlay(
                    Rectangle()
                        .fill(Theme.stageBorderColor(for: stage))
                        .frame(height: 3)
                        .offset(y: 8),
                    alignment: .bottom
                )

            // Cards container
            ScrollView {
                LazyVStack(spacing: 12) {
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
                .padding(.vertical, 8)
            }
            .frame(minHeight: 200)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isTargeted ? Theme.richPlum.opacity(0.08) : Color.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(
                                isTargeted ? Theme.richPlum : Color.clear,
                                style: StrokeStyle(lineWidth: 2, dash: [5])
                            )
                    )
            )
            .onDrop(of: [.text], delegate: ColumnDropDelegate(
                roadmapStore: roadmapStore,
                targetStage: stage,
                isTargeted: $isTargeted
            ))

            // Add button
            Button(action: { roadmapStore.addCard(to: stage) }) {
                HStack {
                    Image(systemName: "plus")
                    Text("Add Initiative")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Theme.richPlum)
                .foregroundColor(.white)
                .font(.system(size: 16, weight: .semibold))
                .cornerRadius(8)
            }
            .buttonStyle(.plain)
            .padding(.top, 12)
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.08), radius: 15, x: 0, y: 4)
    }

    private var emptyState: some View {
        Text("No initiatives yet")
            .foregroundColor(Theme.textMuted)
            .font(.system(size: 16))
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
