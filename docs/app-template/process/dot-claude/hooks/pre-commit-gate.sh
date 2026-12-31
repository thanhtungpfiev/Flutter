#!/usr/bin/env bash
# PreToolUse hook for `git commit`: run the quality gate and block the commit
# (exit 2) when it is red or missing. The gate checks the working tree, so
# stage and commit only what you have verified.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

hook_command_matches 'git +commit' || exit 0

if ! cd "${CLAUDE_PROJECT_DIR:-$(dirname "${BASH_SOURCE[0]}")/../..}"; then
  echo 'Commit bị chặn: không vào được thư mục project.' >&2
  exit 2
fi
if [ ! -f tool/check.sh ]; then
  echo 'Commit bị chặn: chưa có tool/check.sh. Viết cổng chất lượng trước rồi commit lại.' >&2
  exit 2
fi

if out=$(bash tool/check.sh 2>&1); then
  exit 0
fi

{
  echo 'Commit bị chặn: bash tool/check.sh chưa xanh. Sửa nguyên nhân rồi commit lại;'
  echo 'không dùng --no-verify, không tắt lint hay hạ ngưỡng. Phần cuối kết quả của cổng:'
  echo
  printf '%s\n' "$out" | tail -n 25
} >&2
exit 2
