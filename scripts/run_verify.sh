#!/usr/bin/env bash
set -e
cd "$(dirname "$0")/.."

echo "=== [1/7] STATIC ANALYSIS ==="
flutter analyze
(cd packages/mvc_framework && dart analyze)

echo "=== [2/7] FROZEN TESTS VERIFICATION ==="
./scripts/verify_frozen.sh

echo "=== [3/7] ARCHITECTURAL GUARDS ==="
./scripts/guards/guard_azure_secrets.sh
./scripts/guards/guard_speech_isolation.sh
./scripts/guards/guard_fsrs_purity.sh
./scripts/guards/guard_offline_purity.sh
./scripts/guards/guard_mvc_boundaries.sh

echo "=== [4/7] SECURITY AUDIT (SECRETS ISOLATION) ==="
./scripts/security/check_secrets_isolation.sh

echo "=== [5/7] MODEL / MVC FRAMEWORK FLUTTER INDEPENDENCE ==="
for d in lib/src/model packages/mvc_framework/lib; do
  if [ -d "$d" ] && grep -rnE "package:flutter/|dart:ui" "$d"; then
    echo "ARCHITECTURE VIOLATION: $d must not depend on Flutter UI!"
    exit 1
  fi
done

echo "=== [6/7] HEADLESS UNIT TEST EXECUTION ==="
flutter test --no-pub --coverage

echo "=== [7/7] ALL VERIFICATION GATES PASSED SUCCESSFULLY ==="
