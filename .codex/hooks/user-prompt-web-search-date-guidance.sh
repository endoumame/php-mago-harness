#!/bin/bash
# UserPromptSubmit hook: approximate Claude's WebSearch warning for Codex.
# Codex hooks do not intercept WebSearch directly, so this adds guidance when the prompt appears search-related.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=hooks-lib.sh
source "$SCRIPT_DIR/hooks-lib.sh"

prompt="$(jq -r '.prompt // empty')"

if printf '%s\n' "$prompt" | rg -qi '(web ?search|search the web|internet|browse|検索|調査|最新|公式ドキュメント|official docs)'; then
  codex_json_additional_context 'UserPromptSubmit' '⚠️ Web 検索時は必ず「2026」を含めること。'
fi
