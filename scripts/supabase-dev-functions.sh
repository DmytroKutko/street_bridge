#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

ENV_FILE="supabase/.env.local"
if [ ! -f "$ENV_FILE" ]; then
  echo "Notice: $ENV_FILE not found. Falling back to supabase/.env.local.example."
  ENV_FILE="supabase/.env.local.example"
fi

echo "Serving local Supabase TypeScript Edge Functions with $ENV_FILE..."
npx --yes supabase functions serve --env-file "$ENV_FILE"
