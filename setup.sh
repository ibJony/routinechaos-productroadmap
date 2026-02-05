#!/bin/bash
#
# RMLAB Product Roadmap - Setup Script
# This script sets up the development environment for new collaborators
#

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_header() {
    echo ""
    echo -e "${BLUE}============================================${NC}"
    echo -e "${BLUE}  $1${NC}"
    echo -e "${BLUE}============================================${NC}"
    echo ""
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}! $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "  $1"
}

# Detect OS
detect_os() {
    if [[ "$OSTYPE" == "darwin"* ]]; then
        OS="macos"
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        OS="linux"
    else
        print_error "Unsupported operating system: $OSTYPE"
        exit 1
    fi
}

# Check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check prerequisites
check_prerequisites() {
    print_header "Checking Prerequisites"

    local missing_deps=()

    # Check Swift
    if command_exists swift; then
        SWIFT_VERSION=$(swift --version 2>&1 | head -n 1)
        print_success "Swift: $SWIFT_VERSION"
    else
        missing_deps+=("swift")
        print_error "Swift not found"
    fi

    # Check Git
    if command_exists git; then
        GIT_VERSION=$(git --version)
        print_success "Git: $GIT_VERSION"
    else
        missing_deps+=("git")
        print_error "Git not found"
    fi

    # Check Docker (optional)
    if command_exists docker; then
        DOCKER_VERSION=$(docker --version)
        print_success "Docker: $DOCKER_VERSION"
        DOCKER_AVAILABLE=true
    else
        print_warning "Docker not found (optional - needed for cloud sync features)"
        DOCKER_AVAILABLE=false
    fi

    # macOS specific checks
    if [[ "$OS" == "macos" ]]; then
        # Check Xcode Command Line Tools
        if xcode-select -p &>/dev/null; then
            print_success "Xcode Command Line Tools: Installed"
        else
            missing_deps+=("xcode-cli")
            print_error "Xcode Command Line Tools not found"
        fi

        # Check macOS version
        MACOS_VERSION=$(sw_vers -productVersion)
        MACOS_MAJOR=$(echo "$MACOS_VERSION" | cut -d. -f1)
        if [[ "$MACOS_MAJOR" -ge 14 ]]; then
            print_success "macOS version: $MACOS_VERSION (Sonoma or later)"
        else
            print_warning "macOS version: $MACOS_VERSION (macOS 14+ recommended)"
        fi
    fi

    # Linux specific checks
    if [[ "$OS" == "linux" ]]; then
        print_warning "Note: This is a native macOS app. On Linux, you can:"
        print_info "  - Build the Swift package (swift build)"
        print_info "  - Run the Supabase backend"
        print_info "  - The SwiftUI GUI will only work on macOS"
    fi

    # Handle missing dependencies
    if [[ ${#missing_deps[@]} -gt 0 ]]; then
        echo ""
        print_error "Missing required dependencies: ${missing_deps[*]}"
        echo ""
        echo "Installation instructions:"

        for dep in "${missing_deps[@]}"; do
            case "$dep" in
                swift)
                    if [[ "$OS" == "macos" ]]; then
                        echo "  Swift: Install Xcode from the App Store"
                    else
                        echo "  Swift: https://swift.org/download/"
                    fi
                    ;;
                git)
                    if [[ "$OS" == "macos" ]]; then
                        echo "  Git: xcode-select --install"
                    else
                        echo "  Git: sudo apt install git (Ubuntu) or sudo dnf install git (Fedora)"
                    fi
                    ;;
                xcode-cli)
                    echo "  Xcode CLI: xcode-select --install"
                    ;;
            esac
        done

        exit 1
    fi
}

# Resolve dependencies
resolve_dependencies() {
    print_header "Resolving Swift Dependencies"

    echo "Fetching Swift packages..."
    swift package resolve

    print_success "Dependencies resolved"
}

# Build the app
build_app() {
    print_header "Building Application"

    echo "Building in debug mode..."
    swift build

    if [[ "$OS" == "macos" ]]; then
        echo ""
        echo "Creating macOS app bundle..."
        ./build-app.sh
    fi

    print_success "Build complete"
}

# Setup local Supabase (optional)
setup_supabase() {
    print_header "Supabase Setup (Optional)"

    if [[ "$DOCKER_AVAILABLE" != true ]]; then
        print_warning "Docker not available. Skipping Supabase setup."
        print_info "The app works offline by default. To enable cloud sync:"
        print_info "  1. Install Docker Desktop"
        print_info "  2. Run: ./supabase/start.sh"
        return
    fi

    echo "Do you want to set up local Supabase for cloud sync features? (y/n)"
    read -r setup_supabase_choice

    if [[ "$setup_supabase_choice" =~ ^[Yy]$ ]]; then
        # Check if Docker is running
        if ! docker info >/dev/null 2>&1; then
            print_warning "Docker is not running. Please start Docker Desktop and run:"
            print_info "  ./supabase/start.sh"
            return
        fi

        echo "Starting Supabase services..."
        cd supabase && ./start.sh && cd ..

        # Create test users
        create_test_users
    else
        print_info "Skipping Supabase setup. The app will run in offline mode."
    fi
}

# Create test users in Supabase
create_test_users() {
    print_header "Creating Test Users"

    # Wait for services to be ready
    sleep 5

    local SUPABASE_URL="http://localhost:8000"
    local ANON_KEY="eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZS1kZW1vIiwicm9sZSI6ImFub24iLCJleHAiOjE5ODM4MTI5OTZ9.CRXP1A7WOeoJeXxjNni43kdQwgnWNReilDMblYTn_I0"

    echo "Creating admin test user..."
    curl -s -X POST "$SUPABASE_URL/auth/v1/signup" \
        -H "apikey: $ANON_KEY" \
        -H "Content-Type: application/json" \
        -d '{
            "email": "admin@test.rmlab.io",
            "password": "TestAdmin2026"
        }' > /dev/null 2>&1 && print_success "Admin user created" || print_warning "Admin user may already exist"

    echo "Creating member test user..."
    curl -s -X POST "$SUPABASE_URL/auth/v1/signup" \
        -H "apikey: $ANON_KEY" \
        -H "Content-Type: application/json" \
        -d '{
            "email": "member@test.rmlab.io",
            "password": "TestMember2026"
        }' > /dev/null 2>&1 && print_success "Member user created" || print_warning "Member user may already exist"

    echo ""
    print_success "Test users created successfully!"
    echo ""
    echo "Test Credentials:"
    echo "  Admin:  admin@test.rmlab.io / TestAdmin2026"
    echo "  Member: member@test.rmlab.io / TestMember2026"
}

# Print final instructions
print_instructions() {
    print_header "Setup Complete!"

    echo "To run the application:"
    echo ""

    if [[ "$OS" == "macos" ]]; then
        echo "  Option 1 (App Bundle):"
        echo "    open .build/debug/RMLABRoadmap.app"
        echo ""
        echo "  Option 2 (Command Line):"
        echo "    .build/debug/RMLABRoadmap"
    else
        echo "  Note: GUI only works on macOS"
        echo "  Build: swift build"
    fi

    echo ""
    echo "The app runs in offline mode by default (no account needed)."
    echo ""

    if [[ "$DOCKER_AVAILABLE" == true ]]; then
        echo "For cloud sync features:"
        echo "  1. Start Supabase: ./supabase/start.sh"
        echo "  2. In the app Settings, configure:"
        echo "     - Project URL: http://localhost:8000"
        echo "     - Anon Key: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..."
        echo "  3. Create an account or use test credentials"
        echo ""
        echo "To stop Supabase: ./supabase/stop.sh"
    fi

    echo ""
    echo "Happy coding!"
}

# Main execution
main() {
    print_header "RMLAB Product Roadmap Setup"

    echo "This script will set up your development environment."
    echo ""

    detect_os
    print_info "Detected OS: $OS"

    check_prerequisites
    resolve_dependencies
    build_app
    setup_supabase
    print_instructions
}

# Run main function
main "$@"
