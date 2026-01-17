import SwiftUI

struct CardView: View {
    @EnvironmentObject var roadmapStore: RoadmapStore
    let card: Card

    @State private var isHovering = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Stage badge
            Text(card.stage.displayName)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Theme.stageColor(for: card.stage))
                .cornerRadius(12)

            // Title
            Text(card.title)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(Theme.textPrimary)
                .lineLimit(2)

            // Preview text
            if !card.preview.isEmpty {
                Text(card.preview)
                    .font(.system(size: 14))
                    .foregroundColor(Theme.textSecondary)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            LinearGradient(
                colors: [Color.white, Color(hex: "F8F9FA")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isHovering ? Theme.richPlum : Theme.cardBorder, lineWidth: 2)
        )
        .cornerRadius(8)
        .shadow(
            color: isHovering ? Theme.richPlum.opacity(0.15) : Color.black.opacity(0.05),
            radius: isHovering ? 10 : 5,
            x: 0,
            y: isHovering ? 3 : 2
        )
        .offset(y: isHovering ? -2 : 0)
        .animation(.easeInOut(duration: 0.2), value: isHovering)
        .onHover { hovering in
            isHovering = hovering
        }
        .onTapGesture {
            roadmapStore.editCard(card)
        }
        .contextMenu {
            Button("Edit") {
                roadmapStore.editCard(card)
            }

            Divider()

            Menu("Move to...") {
                ForEach(CardStage.allCases) { stage in
                    if stage != card.stage {
                        Button(stage.displayName) {
                            roadmapStore.moveCard(card, to: stage)
                        }
                    }
                }
            }

            Divider()

            Button("Delete", role: .destructive) {
                roadmapStore.deleteCard(card)
            }
        }
    }
}

#Preview {
    VStack {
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
    .environmentObject(RoadmapStore())
}
