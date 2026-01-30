import SwiftUI

struct WelcomeView: View {
    @EnvironmentObject var roadmapStore: RoadmapStore
    @State private var showNewProject = false
    @State private var showProjectSelector = false

    var onDismiss: (() -> Void)?

    var hasProjects: Bool {
        !roadmapStore.projects.isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: 32) {
                // Icon
                ZStack {
                    Circle()
                        .fill(Color.accentColor.opacity(0.15))
                        .frame(width: 120, height: 120)

                    Image(systemName: "map.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(.tint)
                }

                // Welcome text
                VStack(spacing: 12) {
                    Text("Product Roadmap Platform")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(.primary)

                    Text("Plan, track, and ship your product initiatives\nwith a structured methodology.")
                        .font(.system(size: 16))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                }

                // Feature highlights
                HStack(spacing: 40) {
                    FeatureHighlight(
                        icon: "lightbulb.fill",
                        title: "Capture Ideas",
                        description: "Collect and refine your product ideas",
                        color: Theme.creativeLight
                    )

                    FeatureHighlight(
                        icon: "rectangle.split.3x1.fill",
                        title: "Track Progress",
                        description: "Move initiatives through stages",
                        color: Theme.warmLight
                    )

                    FeatureHighlight(
                        icon: "message.fill",
                        title: "AI Assistant",
                        description: "Get help refining your roadmap",
                        color: Theme.clearLight
                    )
                }
                .padding(.vertical, 20)

                // Action buttons
                VStack(spacing: 16) {
                    if hasProjects {
                        // Has projects - show "Get Started" which loads the project
                        Button {
                            onDismiss?()
                            roadmapStore.addCard(to: .ideas)
                        } label: {
                            Label("Create Your First Card", systemImage: "plus")
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)

                        // View Projects button
                        Button {
                            onDismiss?()
                        } label: {
                            Label("View Projects", systemImage: "arrow.right.circle")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                    } else {
                        // No projects - show create project
                        Button {
                            showNewProject = true
                        } label: {
                            Label("Create Project", systemImage: "folder.badge.plus")
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                    }
                }
            }
            .padding(48)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
            .shadow(color: Color.black.opacity(0.1), radius: 20, x: 0, y: 10)

            Spacer()

            // Footer
            HStack(spacing: 4) {
                Text("by")
                    .foregroundStyle(.tertiary)
                Text("RoutineChaos")
                    .foregroundStyle(.secondary)
                    .fontWeight(.medium)
            }
            .font(.system(size: 12))
            .padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            LinearGradient(
                colors: [Theme.background, Theme.backgroundGradientEnd],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .sheet(isPresented: $showNewProject) {
            NewProjectSheet(onProjectCreated: {
                onDismiss?()
            })
                .environmentObject(roadmapStore)
        }
        .sheet(isPresented: $showProjectSelector) {
            ManageProjectsSheet()
                .environmentObject(roadmapStore)
        }
    }
}

struct FeatureHighlight: View {
    let icon: String
    let title: String
    let description: String
    let color: Color

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 56, height: 56)

                Image(systemName: icon)
                    .font(.system(size: 24))
                    .foregroundColor(color)
            }

            VStack(spacing: 4) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)

                Text(description)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(width: 160)
    }
}

#Preview {
    WelcomeView()
        .environmentObject(RoadmapStore())
}
