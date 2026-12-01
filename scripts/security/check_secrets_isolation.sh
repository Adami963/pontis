#!/usr/bin/env bash
# check_secrets_isolation.sh - Phase 7 security gate (ruling R9; S-G1..S-G7).
# Scans every committable file (tracked + untracked-not-ignored, scripts/
# excluded) for client-side secret patterns P1..P5. Matched content is never
# printed: findings are reported as "<id> <path>:<line>" only (S-G5).
# Allow-list: scripts/security/secrets_allowlist.txt, "<id>|<path>|<substring>";
# every entry must match at least one hit, else it is stale (S-G3).
# Usage: ./scripts/security/check_secrets_isolation.sh [root]
# Exit: 0 clean, 1 finding(s) or stale allow-list entry, 2 usage/scan error.
set -euo pipefail

err() {
  echo "SECURITY GATE ERROR: $*" >&2
  exit 2
}

if [ "$#" -gt 1 ]; then
  echo "usage: $0 [root]" >&2
  err "too many arguments"
fi
ROOT="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
[ -d "$ROOT" ] || err "root is not a directory: $ROOT"
cd "$ROOT"
TOP=$(git rev-parse --show-toplevel 2> /dev/null) || err "root is not a git work tree: $ROOT"
[ "$(cd "$TOP" && pwd -P)" = "$(pwd -P)" ] || err "root is not the top of its git work tree: $ROOT"

# S-G1: <id>|<i = case-insensitive, s = case-sensitive>|<ERE>
PATTERNS=(
  'P1|i|service[_-]?role'
  'P2|s|eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.'
  'P3|i|Ocp-Apim-Subscription-Key'
  'P4|s|sb_secret_[A-Za-z0-9_-]{8,}'
  'P5|s|-----BEGIN [A-Z ]*PRIVATE KEY-----'
)

TMP_LIST=$(mktemp)
TMP_L=$(mktemp)
TMP_N=$(mktemp)
trap 'rm -f "$TMP_LIST" "$TMP_L" "$TMP_N"' EXIT

# S-G3: allow-list
ALLOW_FILE="scripts/security/secrets_allowlist.txt"
[ -f "$ALLOW_FILE" ] || err "allow-list not found: $ALLOW_FILE"
A_ID=()
A_PATH=()
A_SUB=()
A_USED=()
n=0
while IFS= read -r raw || [ -n "$raw" ]; do
  n=$((n + 1))
  case "$raw" in
    '' | '#'*) continue ;;
  esac
  IFS='|' read -r aid apath asub <<< "$raw"
  case "$aid" in
    P1 | P2 | P3 | P4 | P5) ;;
    *) err "allow-list line $n: unknown pattern id '$aid'" ;;
  esac
  if [ -z "$apath" ] || [ -z "$asub" ]; then
    err "allow-list line $n: expected <id>|<path>|<substring>"
  fi
  A_ID+=("$aid")
  A_PATH+=("$apath")
  A_SUB+=("$asub")
  A_USED+=(0)
done < "$ALLOW_FILE"

allowed() { # <id> <path> <line content>; marks the matching entry used
  local i
  for i in "${!A_ID[@]}"; do
    if [ "${A_ID[$i]}" = "$1" ] && [ "${A_PATH[$i]}" = "$2" ] \
      && [[ "$3" == *"${A_SUB[$i]}"* ]]; then
      A_USED[i]=1
      return 0
    fi
  done
  return 1
}

# S-G2: committable files, minus scripts/ and files missing on disk
git ls-files -z --cached --others --exclude-standard > "$TMP_LIST" \
  || err "git ls-files failed"
SCAN=()
while IFS= read -r -d '' f; do
  case "$f" in
    scripts/*) continue ;;
  esac
  if [ -f "$f" ]; then
    SCAN+=("$f")
  fi
done < "$TMP_LIST"
[ "${#SCAN[@]}" -gt 0 ] || err "no files to scan under $ROOT"

echo "Scanning ${#SCAN[@]} committable files for client-side secrets (P1-P5)..."
FOUND=0
ALLOWED_N=0
for entry in "${PATTERNS[@]}"; do
  IFS='|' read -r id mode re <<< "$entry"
  opts=(-I -E)
  if [ "$mode" = i ]; then
    opts+=(-i)
  fi
  rc=0
  grep "${opts[@]}" -l -Z -e "$re" -- "${SCAN[@]}" > "$TMP_L" || rc=$?
  [ "$rc" -le 1 ] || err "grep exit $rc on pattern $id"
  hits=()
  while IFS= read -r -d '' f; do
    hits+=("$f")
  done < "$TMP_L"
  for f in "${hits[@]}"; do
    rc=0
    grep "${opts[@]}" -n -e "$re" -- "$f" > "$TMP_N" || rc=$?
    [ "$rc" -eq 0 ] || err "grep exit $rc re-reading $f for pattern $id"
    while IFS= read -r line; do
      num="${line%%:*}"
      if allowed "$id" "$f" "${line#*:}"; then
        echo "ALLOWED $id $f:$num"
        ALLOWED_N=$((ALLOWED_N + 1))
      else
        echo "SECRET $id $f:$num"
        FOUND=$((FOUND + 1))
      fi
    done < "$TMP_N"
  done
done

STALE=0
for i in "${!A_ID[@]}"; do
  if [ "${A_USED[$i]}" -eq 0 ]; then
    echo "STALE ${A_ID[$i]} ${A_PATH[$i]} (allow-list entry matched nothing)"
    STALE=$((STALE + 1))
  fi
done

if [ "$FOUND" -gt 0 ] || [ "$STALE" -gt 0 ]; then
  echo "SECURITY GATE FAILED: $FOUND finding(s), $STALE stale allow-list entry(ies)."
  exit 1
fi
echo "SECURITY GATE PASSED: no client-side secrets (${#SCAN[@]} files scanned, $ALLOWED_N allow-listed)."
