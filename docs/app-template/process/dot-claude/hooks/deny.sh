#!/usr/bin/env bash
# PreToolUse hook: block the Bash call when its command matches the extended
# regex in $1, and show the reason in $2.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

hook_command_matches "$1" || exit 0
echo "$2" >&2
exit 2
