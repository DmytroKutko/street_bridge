#!/usr/bin/env bash
set -euo pipefail

# Checks Dart source file line counts under lib/ against architecture thresholds:
# - UI files (*_screen.dart, *_widget.dart, */screens/*, */widgets/*):
#     soft warning > 200 lines, hard limit > 300 lines
# - Logic / other lib/ files:
#     soft warning > 250 lines, hard limit > 400 lines
# Exempt: generated files (*.g.dart, *.freezed.dart, *.config.dart, lib/gen/*),
#         DI setup (lib/core/di/*), and router table (lib/core/router/*).

UI_SOFT=200
UI_HARD=300
LOGIC_SOFT=250
LOGIC_HARD=400

violations=0
warnings=0
checked=0

while IFS= read -r -d '' file; do
  case "$file" in
    *.g.dart|*.freezed.dart|*.config.dart|lib/gen/*|lib/core/di/*|lib/core/router/*)
      continue
      ;;
  esac

  checked=$((checked + 1))
  lines=$(wc -l < "$file" | tr -d ' ')

  is_ui=0
  case "$file" in
    *_screen.dart|*_widget.dart|*/screens/*.dart|*/widgets/*.dart)
      is_ui=1
      ;;
  esac

  if [ "$is_ui" -eq 1 ]; then
    if [ "$lines" -gt "$UI_HARD" ]; then
      echo "ERROR [UI > ${UI_HARD} lines]: $file ($lines lines) — decompose into smaller StatelessWidget classes"
      violations=$((violations + 1))
    elif [ "$lines" -gt "$UI_SOFT" ]; then
      echo "WARN  [UI > ${UI_SOFT} lines]: $file ($lines lines) — consider extracting child widgets"
      warnings=$((warnings + 1))
    fi
  else
    if [ "$lines" -gt "$LOGIC_HARD" ]; then
      echo "ERROR [Logic > ${LOGIC_HARD} lines]: $file ($lines lines) — split into focused modules/helpers"
      violations=$((violations + 1))
    elif [ "$lines" -gt "$LOGIC_SOFT" ]; then
      echo "WARN  [Logic > ${LOGIC_SOFT} lines]: $file ($lines lines) — consider extracting helper modules"
      warnings=$((warnings + 1))
    fi
  fi
done < <(find lib -type f -name '*.dart' -print0 2>/dev/null | sort -z)

echo "Checked $checked Dart files in lib/: $warnings warning(s), $violations hard violation(s)."

if [ "$violations" -gt 0 ]; then
  exit 1
fi
