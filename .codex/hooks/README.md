# Codex hooks

This directory ports the Claude Code hooks from `.claude/hooks/` to Codex.

Codex loads project hooks from `.codex/hooks.json` after the project `.codex/` layer is trusted. Review and trust these hooks with `/hooks` in the Codex CLI.

## Porting notes

- Codex hooks are enabled by default; `.codex/hooks.json` is used instead of inline `[hooks]` tables to keep hook configuration separate from model settings.
- Codex edit hooks receive `tool_name: "apply_patch"`; the shared helper extracts edited paths from both direct `tool_input.file_path`-style payloads and `apply_patch` command payloads.
- Codex does not currently intercept `WebSearch` with lifecycle hooks, so Claude's inline WebSearch warning is approximated with a `UserPromptSubmit` hook that adds date guidance when the prompt appears search-related.
