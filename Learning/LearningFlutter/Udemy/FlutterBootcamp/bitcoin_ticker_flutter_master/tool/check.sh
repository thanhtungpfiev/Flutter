#!/usr/bin/env bash
# Quality gate: format -> analyze -> test with coverage -> coverage threshold.
# Stops at the first failing step. Works from any working directory.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

if command -v fvm >/dev/null 2>&1; then
  fvm=fvm
elif command -v fvm.bat >/dev/null 2>&1; then
  fvm=fvm.bat
else
  echo 'check.sh: neither fvm nor fvm.bat found on PATH' >&2
  exit 127
fi

step() {
  echo
  echo "==> $1"
}

step 'Format'
"$fvm" dart format --set-exit-if-changed .

step 'Analyze'
"$fvm" flutter analyze --fatal-infos

step 'Test (with coverage)'
"$fvm" flutter test --coverage

step 'Coverage (domain + data)'
"$fvm" dart run tool/check_coverage.dart

echo
echo 'All checks passed.'
