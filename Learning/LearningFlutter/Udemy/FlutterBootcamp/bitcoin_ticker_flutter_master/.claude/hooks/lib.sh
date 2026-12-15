# Shared helper for the PreToolUse hooks. Source it, do not execute it.
#
# The `if` filter in settings.json is best effort: when Claude Code cannot
# parse a complex command it runs the hook anyway. So every hook re-checks
# the command text itself before acting.

# Prints the Bash tool's command from the hook's stdin JSON (no jq on this
# machine). JSON escapes are left as they are, which is fine for matching.
hook_command() {
  sed -n 's/.*"command"[[:space:]]*:[[:space:]]*"\(\(\\.\|[^"\\]\)*\)".*/\1/p' | head -n 1
}

# Succeeds when the hook's command matches the extended regex in $1.
hook_command_matches() {
  hook_command | grep -Eq -- "$1"
}
