#!/usr/bin/env bash
set -e
cd "$(dirname "$0")/.."

echo "=== [1/5] RUNNING STATIC ANALYSIS ==="
flutter analyze
(cd packages/mvc_framework && dart analyze)

echo "=== [2/5] VERIFYING FROZEN TESTS ==="
if [ -f "./scripts/verify_frozen.sh" ]; then
  ./scripts/verify_frozen.sh
else
  echo "(skipped: scripts/verify_frozen.sh not present yet)"
fi

echo "=== [3/5] RUNNING ARCHITECTURAL SECURITY GUARDS ==="
# Guard 1: Azure Speech API keys must never exist in client code
for d in lib assets; do
  if [ -d "$d" ] && grep -rniI "azure.*key" "$d"; then
    echo "SECURITY VIOLATION: Hardcoded Azure key detected in client code!"
    exit 1
  fi
done

# Guard 2: Model layer and mvc_framework must have ZERO Flutter UI dependencies
for d in lib/src/model packages/mvc_framework/lib; do
  if [ -d "$d" ] && grep -rnE "package:flutter/|dart:ui" "$d"; then
    echo "ARCHITECTURE VIOLATION: $d must not depend on Flutter UI!"
    exit 1
  fi
done

echo "=== [4/5] EXECUTING HEADLESS TEST SUITE ==="
flutter test --no-pub --coverage

echo "=== [5/5] ALL VERIFICATION GATES PASSED SUCCESSFULLY ==="
