#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."

PATTERN='azure.*key|Ocp-Apim-Subscription-Key'
found=0
for d in lib assets; do
  if [ -d "$d" ] && grep -rniIE "$PATTERN" "$d"; then
    found=1
  fi
done
if [ "$found" -eq 1 ]; then
  echo "SECURITY GUARD VIOLATION: Azure API secret detected in client repository!"
  echo "Azure Pronunciation Assessment must route strictly through Supabase Edge Functions."
  exit 1
fi
echo "GUARD PASSED: Zero client-side Azure secrets detected."
