#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."

if grep -rnIE "package:(http|dio)/|dart:io|\bHttpClient\b|\bWebSocket\b" lib/src/model/; then
  echo "OFFLINE GUARD VIOLATION: Model package contains direct network/IO client usage!"
  echo "Network sync must be handled exclusively by SyncQueueManager."
  exit 1
fi
echo "GUARD PASSED: Offline model purity verified."
