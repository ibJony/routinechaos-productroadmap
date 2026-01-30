import SwiftUI

struct CardOKRLinkView: View {
    let cardId: Int64
    let projectId: Int64

    @StateObject private var okrStore = OKRStore()
    @State private var linkedKRIds: Set<Int64> = []
    @State private var isLoading = true

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Linked Key Results")
                .font(.headline)

            if isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity)
            } else if okrStore.objectives.isEmpty {
                Text("No OKRs defined for this project")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            } else {
                VStack(spacing: 8) {
                    ForEach(okrStore.objectives) { objective in
                        if !objective.keyResults.isEmpty {
                            DisclosureGroup {
                                ForEach(objective.keyResults) { kr in
                                    KeyResultLinkRow(
                                        keyResult: kr,
                                        isLinked: linkedKRIds.contains(kr.id!),
                                        onToggle: { toggleLink(kr) }
                                    )
                                }
                            } label: {
                                HStack {
                                    Text(objective.title)
                                        .font(.subheadline)
                                        .fontWeight(.medium)

                                    Spacer()

                                    let linkedCount = objective.keyResults.filter { linkedKRIds.contains($0.id!) }.count
                                    if linkedCount > 0 {
                                        Text("\(linkedCount) linked")
                                            .font(.caption)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.accentColor.opacity(0.2))
                                            .clipShape(Capsule())
                                    }
                                }
                            }
                            .padding(8)
                            .background(Color(NSColor.controlBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
                        }
                    }
                }
            }
        }
        .onAppear {
            loadData()
        }
    }

    private func loadData() {
        isLoading = true

        okrStore.loadObjectives(forProject: projectId)

        // Get currently linked KRs
        let linked = okrStore.getLinkedKeyResults(forCard: cardId)
        linkedKRIds = Set(linked.compactMap { $0.id })

        isLoading = false
    }

    private func toggleLink(_ kr: KeyResult) {
        guard let krId = kr.id else { return }

        if linkedKRIds.contains(krId) {
            okrStore.unlinkCard(cardId, from: kr)
            linkedKRIds.remove(krId)
        } else {
            okrStore.linkCard(cardId, to: kr)
            linkedKRIds.insert(krId)
        }
    }
}

struct KeyResultLinkRow: View {
    let keyResult: KeyResult
    let isLinked: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 12) {
                Image(systemName: isLinked ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isLinked ? .accentColor : .secondary)

                VStack(alignment: .leading, spacing: 2) {
                    Text(keyResult.title)
                        .font(.subheadline)
                        .foregroundStyle(.primary)

                    HStack(spacing: 4) {
                        Text("\(keyResult.formattedCurrent) / \(keyResult.formattedTarget)")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Text("\(Int(keyResult.progressPercentage))%")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundStyle(statusColor)
                    }
                }

                Spacer()

                // Mini progress bar
                ProgressView(value: keyResult.progressPercentage / 100)
                    .frame(width: 50)
                    .tint(statusColor)
            }
            .padding(.vertical, 4)
            .padding(.horizontal, 8)
        }
        .buttonStyle(.plain)
    }

    private var statusColor: Color {
        switch keyResult.status {
        case .onTrack: return .green
        case .atRisk: return .orange
        case .behind: return .red
        case .achieved: return .blue
        }
    }
}

#Preview {
    CardOKRLinkView(cardId: 1, projectId: 1)
        .padding()
        .frame(width: 400)
}
