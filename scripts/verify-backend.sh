#!/usr/bin/env bash
set -euo pipefail

# Unified local & CI verification gate for Supabase TypeScript Edge Functions (Deno 2).
# Runs formatting check, linter, TS file-size guard, strict TypeScript type-checking
# (with workspace inheritance enforcement), and Deno unit tests.

if ! command -v deno >/dev/null 2>&1; then
  if [ -x "$HOME/.deno/bin/deno" ]; then
    export PATH="$HOME/.deno/bin:$PATH"
  else
    echo "ERROR: deno binary not found in PATH or \$HOME/.deno/bin." >&2
    echo "Install Deno 2 (https://deno.com/) to run backend checks locally." >&2
    exit 1
  fi
fi

ROOT_CONFIG="supabase/functions/deno.json"
INDEX_HARD=150
MODULE_SOFT=300
MODULE_HARD=400

echo "==> 1/5 Checking TypeScript formatting (deno fmt)..."
deno fmt --check --config "$ROOT_CONFIG" supabase/functions

echo "==> 2/5 Running Deno linter (deno lint)..."
deno lint --config "$ROOT_CONFIG" supabase/functions

echo "==> 3/5 Checking backend TypeScript file sizes..."
violations=0
warnings=0
checked=0
while IFS= read -r -d '' ts_file; do
  case "$ts_file" in
    */database.types.ts|*_test.ts|*.test.ts)
      continue
      ;;
  esac

  checked=$((checked + 1))
  lines=$(wc -l < "$ts_file" | tr -d ' ')

  case "$ts_file" in
    supabase/functions/*/index.ts)
      if [ "$lines" -gt "$INDEX_HARD" ]; then
        echo "ERROR [Entrypoint > ${INDEX_HARD} lines]: $ts_file ($lines lines) — keep transport thin and delegate to domain/data"
        violations=$((violations + 1))
      fi
      ;;
    *)
      if [ "$lines" -gt "$MODULE_HARD" ]; then
        echo "ERROR [Module > ${MODULE_HARD} lines]: $ts_file ($lines lines) — split into focused modules"
        violations=$((violations + 1))
      elif [ "$lines" -gt "$MODULE_SOFT" ]; then
        echo "WARN  [Module > ${MODULE_SOFT} lines]: $ts_file ($lines lines) — consider splitting"
        warnings=$((warnings + 1))
      fi
      ;;
  esac
done < <(find supabase/functions -type f -name '*.ts' -print0 2>/dev/null | sort -z)

echo "Checked $checked TypeScript file(s) in supabase/functions/: $warnings warning(s), $violations hard violation(s)."
if [ "$violations" -gt 0 ]; then
  exit 1
fi

echo "==> 4/5 Running strict TypeScript type check (deno check)..."
while IFS= read -r -d '' shared_file; do
  deno check --config "$ROOT_CONFIG" "$shared_file"
done < <(find supabase/functions/_shared -type f -name '*.ts' -print0 2>/dev/null | sort -z)

while IFS= read -r -d '' fn_config; do
  fn_dir="$(dirname "$fn_config")"
  fn_name="$(basename "$fn_dir")"
  if ! grep -Fq "\"./$fn_name\"" "$ROOT_CONFIG"; then
    echo "ERROR: $fn_config is not listed in $ROOT_CONFIG \"workspace\" array (required to inherit strict compilerOptions)." >&2
    exit 1
  fi
  while IFS= read -r -d '' fn_ts; do
    deno check --config "$fn_config" "$fn_ts"
  done < <(find "$fn_dir" -type f -name '*.ts' -print0 2>/dev/null | sort -z)
done < <(find supabase/functions -mindepth 2 -maxdepth 2 -name 'deno.json' -print0 2>/dev/null | sort -z)

echo "==> 5/5 Running Deno unit tests (deno test)..."
deno test --config "$ROOT_CONFIG" --permit-no-files supabase/functions

echo "ALL BACKEND CHECKS PASSED."
