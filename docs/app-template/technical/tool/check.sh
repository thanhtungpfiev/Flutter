#!/usr/bin/env bash
# Quality gate: format -> analyze -> unit + widget tests -> integration tests
# -> coverage threshold per tier (unit + widget 90%, integration 70%).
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

# The gate and check_coverage.dart only measure lib/features/<feature>/domain and
# .../data. A domain or data folder outside a feature's domain, data and
# presentation folders (layer-first, grouped features) holds code that would
# never be measured, so it fails here instead.
mapfile -t misplaced < <(
  find lib -name '*.dart' \( -path '*/domain/*' -o -path '*/data/*' \) |
    grep -vE '^lib/features/[^/]+/(domain|data|presentation)/' | sort
)
if [ "${#misplaced[@]}" -gt 0 ]; then
  echo >&2
  echo 'check.sh: domain and data code must be under' \
    'lib/features/<feature>/domain or lib/features/<feature>/data:' >&2
  printf '  %s\n' "${misplaced[@]}" >&2
  exit 1
fi

# Two coverage reports, so integration tests walking a branch cannot hide a
# deleted unit test: unit + widget is everything in test/ except
# test/integration/.
unit_lcov=coverage/unit_widget.lcov.info
integration_lcov=coverage/integration.lcov.info
mapfile -t unit_tests < <(
  find test -name '*_test.dart' -not -path 'test/integration/*' | sort
)
if [ "${#unit_tests[@]}" -eq 0 ]; then
  echo 'check.sh: no unit or widget tests found under test/' >&2
  exit 1
fi

# Sequential on purpose: run in parallel, a line reached only through a const
# constructor call can be reported as covered or not depending on which test
# isolate reports first, so the number could read 100% when it is lower.
# Limit: sequential only makes the number repeatable for the same file order
# (the list is sorted). It does not guarantee the lower number: with the same
# --concurrency=1, swapping two test files can still count such a line as
# covered. The real guards are the rules in docs/TECHNICAL.md section 8 (no
# constructor kept only for const test calls) and docs/TESTING.md section 6
# (one test per error branch).
step 'Test: unit + widget (with coverage, sequential)'
"$fvm" flutter test --concurrency=1 --coverage --coverage-path "$unit_lcov" \
  "${unit_tests[@]}"

# Integration tests are required as soon as there is domain or data code. A new
# app has neither, so both integration steps are skipped until then.
mapfile -t integration_tests < <(
  find test/integration -name '*_test.dart' 2>/dev/null | sort
)
mapfile -t layer_files < <(
  find lib/features/*/domain lib/features/*/data -name '*.dart' 2>/dev/null
)
if [ "${#integration_tests[@]}" -eq 0 ] && [ "${#layer_files[@]}" -gt 0 ]; then
  echo >&2
  echo 'check.sh: domain or data code exists but there is no *_test.dart under' \
    'test/integration/' >&2
  exit 1
fi

if [ "${#integration_tests[@]}" -gt 0 ]; then
  step 'Test: integration (with coverage)'
  "$fvm" flutter test --coverage --coverage-path "$integration_lcov" \
    test/integration
else
  step 'Test: integration (skipped: no integration tests, no domain or data code yet)'
fi

step 'Coverage: unit + widget (domain + data, threshold 90%)'
"$fvm" dart run tool/check_coverage.dart "$unit_lcov" 'unit + widget' 90

if [ "${#integration_tests[@]}" -gt 0 ]; then
  step 'Coverage: integration (domain + data, threshold 70%)'
  "$fvm" dart run tool/check_coverage.dart "$integration_lcov" 'integration' 70
fi

echo
echo 'All checks passed.'
