#!/bin/bash
set -euo pipefail

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

tmpdir="$(mktemp -d)"
cleanup() {
  rm -rf "$tmpdir"
}
trap cleanup EXIT

assert_contains() {
  local haystack="$1"
  local needle="$2"

  if [[ "$haystack" != *"$needle"* ]]; then
    printf 'Expected output to contain: %s\nActual output:\n%s\n' "$needle" "$haystack" >&2
    exit 1
  fi
}

patch_payload='{
  "tool_name": "apply_patch",
  "tool_input": {
    "command": "*** Begin Patch\n*** Update File: src/Example.php\n@@\n old\n*** End Patch"
  }
}'
paths="$(printf '%s' "$patch_payload" | bash -c 'source .codex/hooks/hooks-lib.sh; input=$(cat); codex_extract_paths "$input"')"
assert_contains "$paths" 'src/Example.php'

protected_payload='{
  "tool_name": "apply_patch",
  "tool_input": {
    "command": "*** Begin Patch\n*** Update File: mago.toml\n@@\n old\n*** End Patch"
  }
}'
protected_output="$(printf '%s' "$protected_payload" | .codex/hooks/pre-protected-file-guard.sh)"
assert_contains "$protected_output" '"decision": "block"'
assert_contains "$protected_output" 'mago.toml is a protected config file'

secret_payload='{"prompt":"please use ghp_1234567890abcdef token"}'
secret_output="$(printf '%s' "$secret_payload" | .codex/hooks/user-prompt-secret-guard.sh)"
assert_contains "$secret_output" '"decision": "block"'

php_file="$tmpdir/HasSuppression.php"
printf '<?php\n// @mago-ignore lint:example\n' > "$php_file"
relative_php_file="${php_file#"$repo_root/"}"
annotation_payload="$(jq -n --arg file "$relative_php_file" '{tool_name:"apply_patch", tool_input:{file_path:$file}}')"
annotation_output="$(printf '%s' "$annotation_payload" | .codex/hooks/post-mago-annotation-guard.sh)"
assert_contains "$annotation_output" '@mago-ignore'
assert_contains "$annotation_output" 'PostToolUse'

search_payload='{"prompt":"公式ドキュメントを検索して"}'
search_output="$(printf '%s' "$search_payload" | .codex/hooks/user-prompt-web-search-date-guidance.sh)"
assert_contains "$search_output" '2026'

jq empty .codex/hooks.json
