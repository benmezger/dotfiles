#!/usr/bin/env bash
set -euo pipefail

command=$(jq -r '.tool_input.command // empty')

start='(^|[;&|(`[:space:]])\\?([^[:space:]]*/)?'
blocked_patterns=(
  "${start}op[[:space:]]"
)
ask_patterns=(
  "${start}rm([[:space:]]+-[^[:space:]]*)*[[:space:]]+(-[a-zA-Z]*[rR]|--recursive)"
  "${start}find[[:space:]].*-(delete|exec[[:space:]]+([^[:space:]]*/)?rm)"
  "${start}xargs([[:space:]]+-[^[:space:]]+)*[[:space:]]+([^[:space:]]*/)?rm([[:space:]]|$)"
  "${start}git([[:space:]]+-[Cc][[:space:]]+[^[:space:]]+)*[[:space:]]+(commit|reset|rebase|checkout|switch|stash|revert|push|clean)([[:space:]]|$)"
  "${start}git([[:space:]]+-[Cc][[:space:]]+[^[:space:]]+)*[[:space:]]+branch[[:space:]].*(-[a-zA-Z]*[fD]|--force)"
)

for pattern in "${blocked_patterns[@]}"; do
  if grep -Eq -- "$pattern" <<<"$command"; then
    echo "Blocked by block-dangerous.sh: matches '$pattern'. Ask the user to run it." >&2
    exit 2
  fi
done

for pattern in "${ask_patterns[@]}"; do
  if grep -Eq -- "$pattern" <<<"$command"; then
    jq -n --arg reason "block-dangerous.sh: matches '$pattern'" '{
      hookSpecificOutput: {
        hookEventName: "PreToolUse",
        permissionDecision: "ask",
        permissionDecisionReason: $reason
      }
    }'
    exit 0
  fi
done
