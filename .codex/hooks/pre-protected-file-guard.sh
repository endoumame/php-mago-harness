#!/bin/bash
# PreToolUse hook: block edits to protected config files.
# Protected files should not be modified to work around linter/formatter issues.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=hooks-lib.sh
source "$SCRIPT_DIR/hooks-lib.sh"

input="$(cat)"
protected='mago.toml phpunit.xml composer.lock .env'

while IFS= read -r file; do
  [ -n "$file" ] || continue

  for protected_file in $protected; do
    case "$file" in
      *"$protected_file"*)
        reason="BLOCKED: $file is a protected config file. Fix the code, not the linter/formatter config."
        codex_json_block "$reason"
        exit 0
        ;;
    esac
  done
done < <(codex_extract_paths "$input")
