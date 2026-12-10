#!/usr/bin/env bash
# List placeholders that are still unfilled.
# Usage: bash scripts/check-placeholders.sh [--list] [--warn]
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LIST=0
WARN=0
for arg in "$@"; do
  case "$arg" in
    --list) LIST=1 ;;
    --warn) WARN=1 ;;
    *) echo "Unknown argument: $arg"; exit 2 ;;
  esac
done

FILES=(docs/ai/CORE_CONTEXT.md docs/ROADMAP.md PRODUCT.md DESIGN.md LICENSE)
for f in "$ROOT"/docs/business/*.md; do
  [ -f "$f" ] && FILES+=("docs/business/$(basename "$f")")
done

total=0
for rel in "${FILES[@]}"; do
  file="$ROOT/$rel"
  [ -f "$file" ] || continue
  hits="$(sed -E 's/\[[xX ]\]//g' "$file" | grep -nE '(^|[ |(:>*])\[[^]]+\]([^(]|$)|\{\{[A-Z0-9_]+\}\}' || true)"
  [ -n "$hits" ] || continue
  n="$(printf '%s\n' "$hits" | wc -l | tr -d ' ')"
  total=$((total + n))
  echo "$rel: $n"
  if [ "$LIST" -eq 1 ]; then
    printf '%s\n' "$hits" | cut -c1-160 | sed 's/^/    /'
  fi
done

echo "Unfilled placeholders: $total"
if [ "$total" -gt 0 ] && [ "$WARN" -eq 0 ]; then
  exit 1
fi
exit 0
