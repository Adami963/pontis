#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."

FILE="lib/src/model/flashcard/fsrs_scheduler.dart"
if [ ! -f "$FILE" ]; then
  echo "PURITY GUARD ERROR: $FILE not found."
  exit 1
fi
if grep -nE "package:flutter/|dart:(io|html|ui)|DateTime\.now\(" "$FILE"; then
  echo "PURITY GUARD VIOLATION: FsrsScheduler has platform/UI/system-clock dependencies!"
  exit 1
fi
echo "GUARD PASSED: FSRS mathematical engine is 100% pure Dart."
