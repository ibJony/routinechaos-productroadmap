#!/bin/bash

# Start local Supabase services
echo "Starting local Supabase..."
echo ""

cd "$(dirname "$0")"

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
    echo "Error: Docker is not running. Please start Docker Desktop first."
    exit 1
fi

# Start database first
echo "Starting database..."
docker compose up -d db

echo "Waiting for database to be healthy..."
sleep 10

# Ensure database has correct permissions for auth
echo "Configuring database permissions..."

# Set password for supabase_auth_admin
docker exec supabase-db psql -U postgres -c "ALTER ROLE supabase_auth_admin WITH PASSWORD 'postgres';" > /dev/null 2>&1

# Create and configure auth schema
docker exec supabase-db psql -U postgres -c "CREATE SCHEMA IF NOT EXISTS auth AUTHORIZATION supabase_auth_admin;" > /dev/null 2>&1

# Grant permissions on auth schema
docker exec supabase-db psql -U postgres -c "GRANT ALL ON SCHEMA auth TO supabase_auth_admin;" > /dev/null 2>&1
docker exec supabase-db psql -U postgres -c "GRANT USAGE ON SCHEMA auth TO supabase_auth_admin;" > /dev/null 2>&1

# Grant permissions on public schema (for schema_migrations table)
docker exec supabase-db psql -U postgres -c "GRANT ALL ON SCHEMA public TO supabase_auth_admin;" > /dev/null 2>&1
docker exec supabase-db psql -U postgres -c "GRANT CREATE ON SCHEMA public TO supabase_auth_admin;" > /dev/null 2>&1

# Start auth service
echo "Starting auth service..."
docker compose up -d auth

echo "Waiting for auth to be healthy..."
sleep 20

# Check auth status
AUTH_HEALTH=$(docker compose ps auth --format "{{.Health}}" 2>/dev/null)
if [ "$AUTH_HEALTH" != "healthy" ]; then
    echo ""
    echo "Warning: Auth service may not be fully healthy yet."
    echo "Checking logs..."
    docker compose logs auth 2>&1 | tail -10
    echo ""
    echo "If you see errors, try running this script again after a moment."
    echo ""
fi

# Start Kong
echo "Starting API gateway..."
docker compose up -d kong

echo ""
echo "Waiting for services to be ready..."
sleep 10

# Check health
echo ""
echo "Checking service status..."
docker compose ps

echo ""
echo "============================================"
echo "  Local Supabase is ready!"
echo "============================================"
echo ""
echo "Configure your app with these settings:"
echo ""
echo "  Project URL:  http://localhost:8000"
echo ""
echo "  Anon Key:     eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZS1kZW1vIiwicm9sZSI6ImFub24iLCJleHAiOjE5ODM4MTI5OTZ9.CRXP1A7WOeoJeXxjNni43kdQwgnWNReilDMblYTn_I0"
echo ""
echo "============================================"
echo ""
echo "To stop: ./stop.sh"
echo ""
