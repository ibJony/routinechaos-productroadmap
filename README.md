# Product Roadmap Platform - Native macOS App

A native macOS SwiftUI application for managing product roadmap initiatives with team collaboration, OKRs, and strategic priorities.

## Features

### Core Roadmap
- **Roadmap View**: Three-column kanban-style board (Exploration → Prototyping → Production)
- **Ideas View**: Capture raw ideas before they become active initiatives
- **Compost View**: Archive initiatives with lessons learned
- **Drag & Drop**: Move and reorder cards between stages
- **Card Transfers**: Move cards between projects

### Strategic Planning
- **Strategic Priorities**: Define focus areas per project (User Growth, Revenue, Innovation, etc.)
- **OKR Integration**: Create Objectives and Key Results, link cards to KRs
- **Stage Criteria**: Define what's needed to move between stages

### Analytics & Dashboard
- **Leadership Dashboard**: View metrics, shipped initiatives, and OKR progress
- **Stage Distribution**: Visual breakdown of initiatives by stage
- **Achievement Tracking**: Recent wins and completed objectives

### Team Collaboration
- **Organizations**: Create organizations with Owner/Admin/Member roles
- **Teams**: Form teams with Product Owner/PM/Contributor roles
- **Project Grouping**: Link projects to organizations and teams

### Other Features
- **AI Assistant**: Claude-powered assistant for initiative development
- **Multi-project Support**: Manage multiple roadmaps
- **Light/Dark Mode**: Follows system appearance
- **Offline Mode**: Works without cloud authentication
- **Cloud Sync**: Optional Supabase integration for team sync

## Requirements

### macOS (Full Support)
- macOS 14.0 (Sonoma) or later
- Xcode 15.0+ or Swift 5.9+
- Docker Desktop (optional, for cloud sync features)

### Linux (Limited Support)
- Swift 5.9+
- Docker (optional, for running Supabase backend)
- Note: SwiftUI GUI only runs on macOS; Linux can build and run the backend

## Quick Start (Automated Setup)

The easiest way to get started is using the setup script:

```bash
# Clone the repository
git clone https://github.com/ibJony/routinechaos-productroadmap.git
cd routinechaos-productroadmap

# Make scripts executable and run setup
chmod +x setup.sh build-app.sh
./setup.sh
```

The setup script will:
1. Check prerequisites (Swift, Git, Xcode CLI)
2. Resolve Swift package dependencies
3. Build the application
4. Optionally set up local Supabase with test users

## Manual Setup

### Building

```bash
# Resolve dependencies
swift package resolve

# Build debug version
swift build

# Create macOS app bundle
./build-app.sh
```

### Running

```bash
# Option 1: Open the app bundle (macOS)
open .build/debug/RMLABRoadmap.app

# Option 2: Run directly
.build/debug/RMLABRoadmap
```

### Release Build

```bash
swift build -c release
```

## Using the App

1. **Launch the app** - It starts in offline mode by default
2. **Create a project** - Click "Create Project" on first launch
3. **Add initiatives** - Use "Add Initiative" buttons in each column
4. **Right-click cards** - Edit, move, transfer, or delete
5. **Explore tabs** - Roadmap, Ideas, Priorities, OKRs, Dashboard, Teams, Compost

## Setting Up Cloud Sync (Optional)

### Option 1: Local Development (Docker)

**Prerequisites:** Docker Desktop must be installed AND running.

```bash
# Verify Docker is running
docker info
```

1. Start Docker Desktop if not already running
2. Start local Supabase:
   ```bash
   cd supabase && ./start.sh
   ```
3. Configure in app Settings:
   - **Project URL**: `http://localhost:8000`
   - **Anon Key**: `eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZS1kZW1vIiwicm9sZSI6ImFub24iLCJleHAiOjE5ODM4MTI5OTZ9.CRXP1A7WOeoJeXxjNni43kdQwgnWNReilDMblYTn_I0`

**Test Accounts**:
- Admin: `admin@test.rmlab.io` / `TestAdmin2026`
- Member: `member@test.rmlab.io` / `TestMember2026`

### Option 2: Hosted Supabase

1. Create a project at [supabase.com](https://supabase.com)
2. Run the migration in `supabase/migrations/001_organizations.sql`
3. Configure your Project URL and Anon Key in app Settings

## Navigation

| Tab | Description |
|-----|-------------|
| **Roadmap** | Main kanban board (Exploration → Prototyping → Production) |
| **Ideas** | Raw ideas backlog |
| **Priorities** | Strategic priorities per project |
| **OKRs** | Objectives and Key Results |
| **Dashboard** | Metrics and analytics |
| **Teams** | Organizations and team management |
| **Compost** | Archived initiatives |

## Data Storage

- **Offline mode**: `~/Library/Application Support/RMLABRoadmap/users/default/roadmap.db`
- **Authenticated**: `~/Library/Application Support/RMLABRoadmap/users/<user-id>/roadmap.db`

## RMLAB Framework

The app implements the RMLAB Product Roadmap Initiative Development framework:

### Stages

1. **Ideas**: Raw sparks captured for future consideration
2. **Exploration**: Understanding key problems (Problem Definition + Value Explanation)
3. **Prototyping**: Building and testing solutions (Success Metrics + Possible Solutions)
4. **Production**: Taking validated solutions to full build (Solution Requirements)
5. **Compost**: Archived initiatives with lessons learned

### Core Principles

- High integrity commitments to solve problems
- Framed from the user's perspective
- Developed collaboratively
- A living artifact

## Project Structure

```
Sources/
├── Models/
│   ├── Card.swift              # Initiative/card model
│   ├── Project.swift           # Project model
│   ├── Objective.swift         # OKR objective
│   ├── KeyResult.swift         # OKR key result
│   ├── StrategicPriority.swift # Strategic priorities
│   ├── Organization.swift      # Organization model
│   ├── Team.swift              # Team model
│   └── Theme.swift             # UI theming
├── Services/
│   ├── DatabaseService.swift   # SQLite database
│   ├── AuthService.swift       # Supabase auth
│   ├── AnalyticsService.swift  # Stage history tracking
│   └── ...
├── ViewModels/
│   ├── RoadmapStore.swift      # Main state management
│   ├── OKRStore.swift          # OKR state
│   └── DashboardStore.swift    # Dashboard state
└── Views/
    ├── ContentView.swift       # Main container
    ├── RoadmapView.swift       # Kanban board
    ├── CardView.swift          # Initiative card
    ├── OKR/                    # OKR views
    ├── Dashboard/              # Analytics views
    ├── Organization/           # Org management
    └── Team/                   # Team management
```

## License

MIT
