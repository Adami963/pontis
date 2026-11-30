#!/usr/bin/env bash
# HUMAN-ONLY: run at the review gate to snapshot every file under test/
# and, when present, integration_test/ (Phase 7 ruling R4).
set -euo pipefail
cd "$(dirname "$0")/.."

MANIFEST="test/.test_manifest.sha256"
DIRS=(test)
if [ -d integration_test ]; then DIRS+=(integration_test); fi

find "${DIRS[@]}" -type f ! -name '.test_manifest.sha256' -print0 \
  | LC_ALL=C sort -z \
  | xargs -0 -r sha256sum > "$MANIFEST"

echo "Test manifest locked with $(wc -l < "$MANIFEST") files."
