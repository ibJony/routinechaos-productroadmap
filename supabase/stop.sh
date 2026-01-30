#!/bin/bash

# Stop local Supabase services
echo "Stopping local Supabase..."

cd "$(dirname "$0")"

docker compose down

echo "Supabase stopped."
