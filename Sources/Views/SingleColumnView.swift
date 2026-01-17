import SwiftUI

struct SingleColumnView: View {
    @EnvironmentObject var roadmapStore: RoadmapStore
    let stage: CardStage
    let title: String
    var buttonTitle: String = "+ Add"
    var showAddButton: Bool = true

    @State private var isTargeted = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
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
                .onDrop(of: [.text], delegate: SingleColumnDropDelegate(
                    roadmapStore: roadmapStore,
                    targetStage: stage,
                    isTargeted: $isTargeted
                ))

                // Add button
                if showAddButton {
                    Button(action: { roadmapStore.addCard(to: stage) }) {
                        Text(buttonTitle)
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
            }
            .padding(20)
            .background(Color.white)
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.08), radius: 15, x: 0, y: 4)
            .frame(maxWidth: 800)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
    }

    private var emptyState: some View {
        Text(stage == .compost ? "No composted items" : "No items yet")
            .foregroundColor(Theme.textMuted)
            .font(.system(size: 16))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 40)
    }
}

struct SingleColumnDropDelegate: DropDelegate {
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
    SingleColumnView(stage: .ideas, title: "Ideas", buttonTitle: "+ Add Idea")
        .environmentObject(RoadmapStore())
}
