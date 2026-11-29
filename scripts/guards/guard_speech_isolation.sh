#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."

if grep -rnIE "package:(vosk_flutter|speech_to_text|whisper[a-z0-9_]*)/" lib/src/model/; then
  echo "ARCHITECTURE GUARD VIOLATION: Model directly references concrete speech SDKs!"
  echo "All speech access must be abstracted behind SpeechRecognitionService."
  exit 1
fi
echo "GUARD PASSED: Speech engine interface isolation intact."
