#!/usr/bin/env bash
# run_acceptance.sh - Phase 7 acceptance gate (ruling R5).
# Runs every integration_test/**/*_test.dart except perf/ (S-I9) on Linux desktop,
# one `flutter test` per file, and fails loud on anything but a clean pass.
# Not part of run_verify.sh. Final verification = run_verify + run_acceptance.
# Usage: ./scripts/run_acceptance.sh [expected_test_count]
# Exit: 0 passed, 1 acceptance failed, 2 usage/environment error.
set -euo pipefail

cd "$(dirname "$0")/.."

EXPECTED=""
if [ "$#" -gt 1 ]; then
  echo "usage: $0 [expected_test_count]" >&2
  exit 2
fi
if [ "$#" -eq 1 ]; then
  if ! [[ "$1" =~ ^[0-9]+$ ]]; then
    echo "usage: $0 [expected_test_count] (not a number: '$1')" >&2
    exit 2
  fi
  EXPECTED="$1"
fi

if [ -z "${DISPLAY:-}" ] && [ -z "${WAYLAND_DISPLAY:-}" ]; then
  echo "ERROR: no display - DISPLAY and WAYLAND_DISPLAY are both empty." >&2
  echo "Integration tests run with -d linux and need a graphical session." >&2
  exit 2
fi
if ! command -v flutter > /dev/null 2>&1; then
  echo "ERROR: flutter not found on PATH." >&2
  exit 2
fi

OUT=/tmp/pontis_acceptance
rm -rf "$OUT"
mkdir -p "$OUT"
ALL_JSON="$OUT/all.json"
ALL_ERR="$OUT/all_err.txt"
: > "$ALL_JSON"
: > "$ALL_ERR"

mapfile -t FILES < <(find integration_test -path integration_test/perf -prune -o -type f -name '*_test.dart' -print | LC_ALL=C sort)
if [ "${#FILES[@]}" -eq 0 ]; then
  echo "ACCEPTANCE FAILED: no integration_test/**/*_test.dart files found"
  exit 1
fi

# Counts over visible testDone events (hidden setUpAll/tearDownAll excluded).
count_result() {
  grep '"type":"testDone"' "$1" | grep '"hidden":false' | grep -c "\"result\":\"$2\"" || true
}
count_skipped() {
  grep '"type":"testDone"' "$1" | grep '"hidden":false' | grep -c '"skipped":true' || true
}
# testWidgets exceptions can surface in print events as well as error events.
count_thrown() {
  grep -E '"type":"(print|error)"' "$1" | grep -c 'was thrown' || true
}

TOTAL=0
PROBLEMS=()
for f in "${FILES[@]}"; do
  tag="${f//\//_}"
  json="$OUT/${tag%.dart}.json"
  err="$OUT/${tag%.dart}_err.txt"
  echo "== $f"
  rc=0
  flutter test --no-pub --reporter json "$f" -d linux > "$json" 2> "$err" || rc=$?
  cat "$json" >> "$ALL_JSON"
  cat "$err" >> "$ALL_ERR"
  s=$(count_result "$json" success)
  fl=$(count_result "$json" failure)
  e=$(count_result "$json" error)
  sk=$(count_skipped "$json")
  th=$(count_thrown "$json")
  eb=$(wc -c < "$err")
  printf '   success=%s failure=%s error=%s skipped=%s thrown=%s exit=%s stderr_bytes=%s\n' \
    "$s" "$fl" "$e" "$sk" "$th" "$rc" "$eb"
  [ "$rc" -eq 0 ] || PROBLEMS+=("$f: flutter exit code $rc")
  [ "$fl" -eq 0 ] || PROBLEMS+=("$f: $fl failure(s)")
  [ "$e" -eq 0 ] || PROBLEMS+=("$f: $e error(s)")
  [ "$sk" -eq 0 ] || PROBLEMS+=("$f: $sk skipped")
  [ "$th" -eq 0 ] || PROBLEMS+=("$f: $th exception(s) thrown")
  [ "$eb" -eq 0 ] || PROBLEMS+=("$f: stderr not empty ($eb bytes)")
  [ "$s" -gt 0 ] || PROBLEMS+=("$f: 0 passing tests")
  TOTAL=$((TOTAL + s))
done

if [ -n "$EXPECTED" ] && [ "$TOTAL" -ne "$EXPECTED" ]; then
  PROBLEMS+=("expected $EXPECTED tests, got $TOTAL")
fi

echo "Files: ${#FILES[@]}; logs in $OUT"
if [ "${#PROBLEMS[@]}" -gt 0 ]; then
  echo "ACCEPTANCE FAILED: ${#PROBLEMS[@]} problem(s)"
  for p in "${PROBLEMS[@]}"; do
    echo "  - $p"
  done
  exit 1
fi
echo "ACCEPTANCE PASSED: $TOTAL integration tests"
