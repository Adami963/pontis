#!/usr/bin/env bash
# run_benchmarks.sh - Phase 7 performance proxies (rulings R8, S-I1..S-I12).
# Runs every integration_test/perf/*_test.dart on the Linux desktop device
# (debug mode, a pessimistic proxy for the SRS 3.3 phone targets), one
# `flutter test` per file, then re-checks every PONTIS_BENCH sample line:
#   PONTIS_BENCH id=<SRS id> kind=<k> sample=<n> warmup=<0|1> ms=<x.xxx> threshold_ms=<t>
# Warm-up samples are reported but never gated. Not part of run_verify.sh.
# Usage: ./scripts/benchmarks/run_benchmarks.sh [expected_test_count]
# Exit: 0 passed, 1 benchmarks failed, 2 usage/environment error.
set -euo pipefail

cd "$(dirname "$0")/../.."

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

OUT=/tmp/pontis_benchmarks
rm -rf "$OUT"
mkdir -p "$OUT"
SAMPLES="$OUT/samples.txt"
RESULTS="$OUT/results.tsv"
: > "$SAMPLES"

mapfile -t FILES < <(find integration_test/perf -type f -name '*_test.dart' 2> /dev/null | LC_ALL=C sort)
if [ "${#FILES[@]}" -eq 0 ]; then
  echo "BENCHMARKS FAILED: no integration_test/perf/*_test.dart files found"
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
  n=$( { grep '"type":"print"' "$json" || true; } \
    | { grep -o '"message":"PONTIS_BENCH[^"]*"' || true; } \
    | sed -e 's/^"message":"//' -e 's/"$//' \
    | awk -v file="$f" '{ print file "\t" $0 }' | tee -a "$SAMPLES" | wc -l)
  [ "$n" -gt 0 ] || PROBLEMS+=("$f: no PONTIS_BENCH samples")
  TOTAL=$((TOTAL + s))
done

if [ -n "$EXPECTED" ] && [ "$TOTAL" -ne "$EXPECTED" ]; then
  PROBLEMS+=("expected $EXPECTED tests, got $TOTAL")
fi

# Validate every sample line and write results.tsv
# (file, id, kind, sample, warmup, ms, threshold_ms).
printf 'file\tid\tkind\tsample\twarmup\tms\tthreshold_ms\n' > "$RESULTS"
mapfile -t SAMPLE_PROBLEMS < <(awk -F '\t' -v results="$RESULTS" '
  {
    file = $1
    line = $2
    if (line !~ /^PONTIS_BENCH id=SRS-3\.3-[A-Z]+-[0-9]+ kind=[a-z]+ sample=[0-9]+ warmup=[01] ms=[0-9]+\.[0-9][0-9][0-9] threshold_ms=[0-9]+$/) {
      print file ": malformed sample line: " line
      next
    }
    split(line, w, " ")
    split(w[2], a, "="); id = a[2]
    split(w[3], a, "="); kind = a[2]
    split(w[4], a, "="); sample = a[2]
    split(w[5], a, "="); warm = a[2]
    split(w[6], a, "="); ms = a[2]
    split(w[7], a, "="); thr = a[2]
    key = id SUBSEP kind SUBSEP sample
    if (key in seen) {
      print file ": duplicate sample " id " " kind " " sample
      next
    }
    seen[key] = 1
    printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\n", file, id, kind, sample, warm, ms, thr >> results
    if (warm == 0 && ms + 0 > thr + 0) {
      print id " " kind " sample " sample ": " ms " ms > threshold " thr " ms"
    }
  }
' "$SAMPLES")
if [ "${#SAMPLE_PROBLEMS[@]}" -gt 0 ]; then
  PROBLEMS+=("${SAMPLE_PROBLEMS[@]}")
fi

# Summary per id/kind over timed (warmup=0) samples.
SUMMARY="$OUT/summary.txt"
tail -n +2 "$RESULTS" | LC_ALL=C sort -t "$(printf '\t')" -k2,2 -k3,3 -k6,6g \
  | awk -F '\t' '
  function flush(   med, head) {
    if (g == "") return
    if (n == 0) {
      print "PROBLEM " gid " " gkind ": no timed samples (warm-up only)"
    } else {
      if (n % 2 == 1) med = v[(n + 1) / 2]
      else med = (v[n / 2] + v[n / 2 + 1]) / 2
      head = 100 * (1 - v[n] / gthr)
      printf "   %s %s: n=%d warmup=%d min=%.3f median=%.3f max=%.3f threshold=%d headroom=%.1f%%\n", \
        gid, gkind, n, nw, v[1], med, v[n], gthr, head
      if (v[n] > gthr / 2) {
        printf "   WARN %s %s: max %.3f ms is over 50%% of the %d ms threshold\n", \
          gid, gkind, v[n], gthr
      }
    }
    if (mixed) print "PROBLEM " gid " " gkind ": inconsistent threshold_ms values"
  }
  {
    k = $2 SUBSEP $3
    if (k != g) {
      flush()
      g = k; gid = $2; gkind = $3; gthr = $7 + 0; n = 0; nw = 0; mixed = 0
      split("", v)
    }
    if ($7 + 0 != gthr) mixed = 1
    if ($5 == 1) { nw++ } else { n++; v[n] = $6 + 0 }
  }
  END { flush() }
' > "$SUMMARY"
echo "Summary (timed samples; warm-up excluded):"
grep -v '^PROBLEM ' "$SUMMARY" || true
mapfile -t SUMMARY_PROBLEMS < <(grep '^PROBLEM ' "$SUMMARY" | sed 's/^PROBLEM //' || true)
if [ "${#SUMMARY_PROBLEMS[@]}" -gt 0 ]; then
  PROBLEMS+=("${SUMMARY_PROBLEMS[@]}")
fi

TIMED=$(awk -F '\t' 'NR > 1 && $5 == 0' "$RESULTS" | wc -l)
WARM=$(awk -F '\t' 'NR > 1 && $5 == 1' "$RESULTS" | wc -l)
echo "Files: ${#FILES[@]}; samples: $TIMED timed, $WARM warm-up; logs in $OUT"
if [ "${#PROBLEMS[@]}" -gt 0 ]; then
  echo "BENCHMARKS FAILED: ${#PROBLEMS[@]} problem(s)"
  for p in "${PROBLEMS[@]}"; do
    echo "  - $p"
  done
  exit 1
fi
echo "BENCHMARKS PASSED: $TOTAL perf tests, $TIMED timed samples within threshold"
