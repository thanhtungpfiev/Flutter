#!/usr/bin/env bash
# PreToolUse hook: ask the user before the Bash call runs when its command
# matches the extended regex in $1. The reason in $2 must not contain double
# quotes or backslashes.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

hook_command_matches "$1" || exit 0
printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"%s"}}\n' "$2"
