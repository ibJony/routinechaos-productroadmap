import SwiftUI

struct ImportExportView: View {
    @EnvironmentObject var roadmapStore: RoadmapStore
    @Environment(\.dismiss) var dismiss

    @State private var jsonText: String = ""
    @State private var mode: Mode = .export
    @State private var statusMessage: String?
    @State private var isSuccess: Bool = true

    enum Mode {
        case export
        case `import`
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text(mode == .export ? "Export Data" : "Import Data")
                    .font(.system(size: 20, weight: .bold))

                Spacer()

                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.escape, modifiers: [])
            }
            .padding(20)
            .background(.bar)

            // Mode selector
            Picker("Mode", selection: $mode) {
                Text("Export").tag(Mode.export)
                Text("Import").tag(Mode.import)
            }
            .pickerStyle(.segmented)
            .padding(20)

            // JSON text area
            VStack(alignment: .leading, spacing: 8) {
                Text("Card Data (JSON)")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)

                TextEditor(text: $jsonText)
                    .font(.system(.body, design: .monospaced))
                    .frame(minHeight: 250)
                    .scrollContentBackground(.hidden)
                    .background(Color(NSColor.textBackgroundColor))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color(NSColor.separatorColor), lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            .padding(.horizontal, 20)

            // Status message
            if let message = statusMessage {
                HStack {
                    Image(systemName: isSuccess ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundColor(isSuccess ? .green : .orange)
                    Text(message)
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
            }

            Spacer()

            // Buttons
            HStack(spacing: 12) {
                if mode == .export {
                    Button("Copy to Clipboard") {
                        copyToClipboard()
                    }
                    .buttonStyle(.borderedProminent)

                    Button("Save to File") {
                        saveToFile()
                    }
                    .buttonStyle(.bordered)
                } else {
                    Button("Import Cards") {
                        importCards()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(jsonText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    Button("Load from File") {
                        loadFromFile()
                    }
                    .buttonStyle(.bordered)
                }

                Spacer()

                Button("Close") {
                    dismiss()
                }
                .buttonStyle(.bordered)
            }
            .padding(20)
            .background(.bar)
        }
        .frame(width: 600, height: 500)
        .onAppear {
            if mode == .export {
                loadExportData()
            }
        }
        .onChange(of: mode) { _, newMode in
            if newMode == .export {
                loadExportData()
            } else {
                jsonText = ""
            }
            statusMessage = nil
        }
    }

    private func loadExportData() {
        if let json = roadmapStore.exportToJSON() {
            jsonText = json
        }
    }

    private func copyToClipboard() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(jsonText, forType: .string)
        showStatus("Copied to clipboard", success: true)
    }

    private func saveToFile() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "roadmap-export.json"

        if panel.runModal() == .OK, let url = panel.url {
            do {
                try jsonText.write(to: url, atomically: true, encoding: .utf8)
                showStatus("Saved to \(url.lastPathComponent)", success: true)
            } catch {
                showStatus("Failed to save: \(error.localizedDescription)", success: false)
            }
        }
    }

    private func loadFromFile() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.json]

        if panel.runModal() == .OK, let url = panel.url {
            do {
                jsonText = try String(contentsOf: url, encoding: .utf8)
                showStatus("Loaded from \(url.lastPathComponent)", success: true)
            } catch {
                showStatus("Failed to load: \(error.localizedDescription)", success: false)
            }
        }
    }

    private func importCards() {
        let trimmedJson = jsonText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedJson.isEmpty else { return }

        roadmapStore.importFromJSON(trimmedJson)
        showStatus("Cards imported successfully", success: true)
    }

    private func showStatus(_ message: String, success: Bool) {
        statusMessage = message
        isSuccess = success
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            statusMessage = nil
        }
    }
}

#Preview {
    ImportExportView()
        .environmentObject(RoadmapStore())
}
