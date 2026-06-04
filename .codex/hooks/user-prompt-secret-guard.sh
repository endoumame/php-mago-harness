#!/bin/bash
# UserPromptSubmit hook: block prompts containing API keys or tokens.
set -euo pipefail

prompt="$(jq -r '.prompt // empty')"

if printf '%s\n' "$prompt" | rg -qi '(sk-[a-zA-Z0-9]{20,}|xoxb-|ghp_|AKIA[A-Z0-9]{16})'; then
  jq -n '{decision:"block", reason:"⚠️ API キーやトークンが含まれています。1Password などで管理してください。"}'
fi
