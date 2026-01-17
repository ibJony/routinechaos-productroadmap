# RMLAB Product Roadmap - Native macOS App

A native macOS SwiftUI application for managing product roadmap initiatives using the RMLAB framework.

## Features

- **Roadmap View**: Three-column kanban-style board with Exploration, Prototyping, and Production stages
- **Ideas View**: Capture raw ideas before they become active initiatives
- **Compost View**: Archive initiatives that won't be pursued, with lessons learned
- **Drag & Drop**: Move cards between stages and reorder within columns
- **AI Assistant**: Claude-powered assistant to help develop initiatives through conversation
- **Keychain Storage**: Secure storage for your Anthropic API key
- **Import/Export**: JSON import/export and SQLite database import from the web app

## Requirements

- macOS 14.0 (Sonoma) or later
- Xcode 15.0+ (for building)
- Swift 5.9+

## Building

```bash
cd rmlab-roadmap-native
swift build
```

To run:
```bash
.build/debug/RMLABRoadmap
```

Or build a release:
```bash
swift build -c release
```

## Importing Data from Web App

If you have existing data from the web-based RMLAB Roadmap app:

1. Open Settings (Cmd+,)
2. Go to the "Import" tab
3. Enter the path to your `roadmap.db` file (typically `~/rmlab-roadmap/backend/roadmap.db`)
4. Click "Import Database"

## Setting Up AI Assistant

1. Open Settings (Cmd+,)
2. Go to the "API Key" tab
3. Enter your Anthropic API key
4. Click "Save API Key"

Your API key is stored securely in the macOS Keychain.

## RMLAB Framework

The app implements the RMLAB Product Roadmap Initiative Development framework:

### Five Categories

1. **Ideas**: Raw sparks captured for future consideration
2. **Exploration**: Understanding key problems (requires Problem Definition + Value Explanation)
3. **Prototyping**: Building and testing solutions (adds Success Metrics + Possible Solutions)
4. **Production**: Taking validated solutions to full build (adds Solution Requirements)
5. **Compost**: Archived initiatives with lessons learned

### Core Principles

- High integrity commitments to solve problems
- Framed from the user's perspective
- Developed collaboratively
- A living artifact

## Project Structure

```
rmlab-roadmap-native/
├── Package.swift
├── Sources/
│   ├── RMLABRoadmapApp.swift
│   ├── Models/
│   │   ├── Card.swift
│   │   └── Theme.swift
│   ├── Services/
│   │   ├── DatabaseService.swift
│   │   ├── KeychainService.swift
│   │   └── ChatService.swift
│   ├── ViewModels/
│   │   └── RoadmapStore.swift
│   └── Views/
│       ├── ContentView.swift
│       ├── RoadmapView.swift
│       ├── SingleColumnView.swift
│       ├── CardView.swift
│       ├── CardEditorView.swift
│       ├── ChatPanelView.swift
│       ├── SettingsView.swift
│       └── ImportExportView.swift
└── README.md
```

## License

MIT
