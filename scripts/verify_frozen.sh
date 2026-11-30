#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

MANIFEST="test/.test_manifest.sha256"
# Frozen roots (Phase 7 ruling R4): test/ always, integration_test/ when present.
DIRS=(test)
if [ -d integration_test ]; then DIRS+=(integration_test); fi

if [ ! -f "$MANIFEST" ]; then
  echo "ERROR: Frozen test manifest ($MANIFEST) not found. Run scripts/freeze_tests.sh first."
  exit 1
fi

echo "Verifying test suite integrity against frozen manifest..."
sha256sum -c "$MANIFEST" --quiet

expected="$(awk '{print $2}' "$MANIFEST" | LC_ALL=C sort)"
actual="$(find "${DIRS[@]}" -type f ! -name '.test_manifest.sha256' | LC_ALL=C sort)"
if [ "$expected" != "$actual" ]; then
  echo "ERROR: Files under ${DIRS[*]} were added or removed since the freeze:"
  diff <(printf '%s\n' "$expected") <(printf '%s\n' "$actual") || true
  exit 1
fi

echo "FROZEN TEST CHECK PASSED: All test files are untampered."
