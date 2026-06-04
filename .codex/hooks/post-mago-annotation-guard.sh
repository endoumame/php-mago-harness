#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=hooks-lib.sh
source "$SCRIPT_DIR/hooks-lib.sh"

input="$(cat)"
repo_root="$(codex_repo_root)"
cd "$repo_root"

messages=()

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

  found=""
  details=""

  if matches="$(rg -n '@mago-expect' "$file" 2>/dev/null)"; then
    found='@mago-expect'
    details="$matches"
  fi

  if matches="$(rg -n '@mago-ignore' "$file" 2>/dev/null)"; then
    if [ -n "$found" ]; then
      found="$found and @mago-ignore"
    else
      found='@mago-ignore'
    fi
    details="${details:+$details
}$matches"
  fi

  if [ -n "$found" ]; then
    messages+=("[POLICY VIOLATION] ${found} annotation(s) detected in ${file}:
${details}

This project PROHIBITS the use of @mago-expect and @mago-ignore annotations (see ADR: docs/ADR/20260322-allow-mago-ignore-for-slim-route-handlers.md).
You MUST:
1. Remove the ${found} annotation(s) you just wrote
2. Fix the underlying code issue that the annotation was suppressing
3. If the mago warning is unavoidable due to framework constraints, leave the warning as-is (do NOT suppress it)
Do NOT add @mago-expect or @mago-ignore to project source code.")
  fi
done < <(codex_extract_paths "$input")

if [ "${#messages[@]}" -gt 0 ]; then
  msg="$(printf '%s\n\n' "${messages[@]}")"
  codex_json_additional_context 'PostToolUse' "$msg"
fi
