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
                HStack(spacing: 10) {
                    Image(systemName: stage.iconName)
                        .font(.title2)
                        .foregroundStyle(Theme.stageColor(for: stage))

                    Text(title)
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)

                    Spacer()

                    Text("\(roadmapStore.cards(for: stage).count)")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.quaternary, in: Capsule())
                }
                .padding(.bottom, 16)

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
                        .fill(isTargeted ? Theme.stageColor(for: stage).opacity(0.1) : Color.clear)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(
                                    isTargeted ? Theme.stageColor(for: stage) : Color.clear,
                                    style: StrokeStyle(lineWidth: 2, dash: [5])
                                )
                        )
                )
                .onDrop(of: [.text], delegate: SingleColumnDropDelegate(
                    roadmapStore: roadmapStore,
                    targetStage: stage,
                    isTargeted: $isTargeted
                ))

                // Add button - native style
                if showAddButton {
                    Button {
                        roadmapStore.addCard(to: stage)
                    } label: {
                        Label(buttonTitle, systemImage: "plus")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .padding(.top, 12)
                }
            }
            .padding(20)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
            .frame(maxWidth: 800)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: stage.iconName)
                .font(.largeTitle)
                .foregroundStyle(.tertiary)
            Text(stage == .compost ? "No composted items" : "No items yet")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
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
