#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=hooks-lib.sh
source "$SCRIPT_DIR/hooks-lib.sh"

input="$(cat)"
repo_root="$(codex_repo_root)"
cd "$repo_root"

diag=""

while IFS= read -r file; do
  [ -n "$file" ] || continue

  case "$file" in
    *.php) ;;
    *) continue ;;
  esac

  if codex_is_vendor_path "$file"; then
    continue
  fi

  [ -f "$file" ] || continue

  # Format the file, but never let formatting failures hide the original edit result.
  vendor/bin/mago fmt "$file" >/dev/null 2>&1 || true

  lint="$(vendor/bin/mago lint "$file" 2>&1 | head -20)" || true
  if printf '%s\n' "$lint" | rg -q '(error|warning|help)\['; then
    diag="${diag:+$diag
}$lint"
  fi

  analyze="$(vendor/bin/mago analyze "$file" 2>&1 | head -20)" || true
  if printf '%s\n' "$analyze" | rg -q '(error|warning|help)\['; then
    diag="${diag:+$diag
}$analyze"
  fi
done < <(codex_extract_paths "$input")

if [ -n "$diag" ]; then
  codex_json_additional_context 'PostToolUse' "$diag"
fi
