#!/bin/bash
# Shared helpers for Codex lifecycle hooks.
set -euo pipefail

codex_repo_root() {
  if [ -n "${CODEX_PROJECT_DIR:-}" ]; then
    printf '%s\n' "$CODEX_PROJECT_DIR"
    return
  fi

  if git_root="$(git rev-parse --show-toplevel 2>/dev/null)"; then
    printf '%s\n' "$git_root"
    return
  fi

  pwd
}

codex_json_paths() {
  jq -r '
    def scalar_paths:
      .tool_input.file_path?,
      .tool_input.path?,
      .tool_input.notebook_path?;
    def array_paths:
      (.tool_input.paths[]? // empty),
      (.tool_input.files[]? // empty),
      (.tool_input.edits[]?.file_path // empty),
      (.tool_input.edits[]?.path // empty);
    scalar_paths, array_paths
    | select(type == "string" and length > 0)
  ' 2>/dev/null || true
}

codex_patch_paths() {
  jq -r '.tool_input.command // empty' 2>/dev/null | awk '
    /^\*\*\* (Add|Update|Delete) File: / {
      path = $0
      sub(/^\*\*\* (Add|Update|Delete) File: /, "", path)
      print path
      next
    }
    /^diff --git a\// {
      path = $0
      sub(/^diff --git a\/[^[:space:]]+ b\//, "", path)
      print path
      next
    }
    /^\+\+\+ b\// {
      path = $0
      sub(/^\+\+\+ b\//, "", path)
      print path
      next
    }
  ' || true
}

codex_extract_paths() {
  local input="$1"

  {
    printf '%s' "$input" | codex_json_paths
    printf '%s' "$input" | codex_patch_paths
  } | sed 's#^./##' | awk 'NF && !seen[$0]++'
}

codex_is_vendor_path() {
  local path="$1"

  case "$path" in
    vendor/*|*/vendor/*) return 0 ;;
    *) return 1 ;;
  esac
}

codex_json_additional_context() {
  local event_name="$1"
  local message="$2"

  jq -Rn --arg event_name "$event_name" --arg message "$message" '{
    hookSpecificOutput: {
      hookEventName: $event_name,
      additionalContext: $message
    }
  }'
}

codex_json_block() {
  local reason="$1"

  jq -Rn --arg reason "$reason" '{
    decision: "block",
    reason: $reason
  }'
}
