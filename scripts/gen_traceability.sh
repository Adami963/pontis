#!/usr/bin/env bash
# Pontis requirement-to-test traceability gate (Phase 8, Step 12).
# Requirements = the "shall" bullets of SRS sections 3.1-3.5 and 4.1-4.6, plus the Stimulus/Response pairs of
# sections 3.2.x.2. The SRS carries no IDs; IDs are derived (SRS-<section>-<group>-<n>) and recorded in
# docs/traceability/requirements_register.tsv. Tests cite them in test() names (primary) or comments (secondary).
# Usage:  scripts/gen_traceability.sh                 gate; writes reports/traceability_matrix.md; exit 0 only if all checks pass
#         scripts/gen_traceability.sh --inventory     read-only: lists SRS bullets and cited IDs to stdout (no register needed)
# Gate failures: UNCOVERED (TESTED row with no citing test), STALE (DEFERRED row that tests cite), ORPHAN (cited ID not
# in the register), COUNT (register rows per section differ from the live SRS count), BADROW (missing reason or status).
# Status values: TESTED (a frozen test cites the ID), DEFERRED (reason from the deferral log), GAP (in scope, no citing test,
# listed for a human ruling). DEFERRED and GAP rows are reported with their reason and are never counted as covered.
cd "$(dirname "$0")/.." || exit 2
SRS="${PONTIS_SRS:-docs/srs/SRS_Project_Description.md}"
REG="${PONTIS_REGISTER:-docs/traceability/requirements_register.tsv}"
OUTM="${PONTIS_MATRIX:-reports/traceability_matrix.md}"
W=$(mktemp -d /tmp/pontis_trace.XXXXXX) || exit 2
trap 'rm -rf "$W"' EXIT
TOKEN_RE='SRS-[0-9]+([.][0-9]+)*-([A-Z][A-Z0-9]*-)?[0-9]+'

[ -f "$SRS" ] || { echo "ERROR: SRS not found: $SRS"; exit 2; }

# ---- 1. live SRS enumeration: section<TAB>kind<TAB>group<TAB>ordinal<TAB>text   (kind = shall | sr)
awk '
function clean(s) { gsub(/\*\*/, "", s); gsub(/\t/, " ", s); gsub(/^ +/, "", s); gsub(/ +$/, "", s); return s }
/^#+ +[0-9]/ { s = $0; sub(/^#+ +/, "", s); split(s, a, " "); sec = a[1]; sub(/\.$/, "", sec); grp = ""; ord = 0; sr = 0; next }
/^[0-9]+\.[0-9]+(\.[0-9]+)+[ \t]+[A-Z]/ { split($0, a, /[ \t]/); sec = a[1]; grp = ""; ord = 0; sr = 0; next }
sec !~ /^[34](\.|$)/ { next }
/^ *-/ {
  t = $0; sub(/^ *- */, "", t); t = clean(t)
  if (t ~ /^Stimulus/) { sr++; printf "%s\tsr\t-\t%d\t%s\n", sec, sr, substr(t, 1, 80); next }
  if (t ~ /^Response/) { next }
  if (tolower(t) ~ /(^|[^a-z])shall([^a-z]|$)/) { ord++; printf "%s\tshall\t%s\t%d\t%s\n", sec, grp, ord, substr(t, 1, 90); next }
  if (t != "") { grp = t; ord = 0 }
}' "$SRS" > "$W/live.tsv"

# ---- 2. citations from tests: token<TAB>kind<TAB>file   (kind = primary | secondary)
git grep -nE "$TOKEN_RE" -- test integration_test 2>/dev/null |
awk -v re="$TOKEN_RE" '
{
  p = index($0, ":"); f = substr($0, 1, p - 1); r = substr($0, p + 1)
  p = index(r, ":"); r = substr(r, p + 1)
  kind = "secondary"
  if (r !~ /^[ \t]*\/\// && r !~ /group\(/) {
    if (r ~ /(test|testWidgets)\(/ || r ~ /^[ \t]*[\047"]/) kind = "primary"
  }
  s = r
  while (match(s, re)) { printf "%s\t%s\t%s\n", substr(s, RSTART, RLENGTH), kind, f; s = substr(s, RSTART + RLENGTH) }
}' | LC_ALL=C sort -u > "$W/cites.tsv"

if [ "${1:-}" = "--inventory" ]; then
  echo "=== LIVE SRS COUNTS (section: shall bullets / stimulus pairs)"
  awk -F'\t' '{ if ($2 == "shall") a[$1]++; else b[$1]++; s[$1] = 1 } END { for (k in s) printf "%s\t%d\t%d\n", k, a[k], b[k] }' "$W/live.tsv" | sort -V
  echo "total shall bullets: $(awk -F'\t' '$2=="shall"' "$W/live.tsv" | wc -l | tr -d ' ')   stimulus pairs: $(awk -F'\t' '$2=="sr"' "$W/live.tsv" | wc -l | tr -d ' ')"
  echo "=== LIVE SRS ENUMERATION (section | kind | group | ordinal | text)"
  sort -t "$(printf '\t')" -k1,1V -s "$W/live.tsv" | awk -F'\t' '{ printf "%-9s %-5s %-46s %2s  %s\n", $1, $2, substr($3, 1, 46), $4, $5 }'
  echo "=== CITED SRS IDS (id | primary | secondary | files)"
  awk -F'\t' '{ if ($2 == "primary") p[$1]++; else s[$1]++; f[$1] = f[$1] (index(f[$1], $3) ? "" : " " $3); k[$1] = 1 } END { for (i in k) printf "%s\t%d\t%d\t%s\n", i, p[i], s[i], f[i] }' "$W/cites.tsv" | sort -V | awk -F'\t' '{ printf "%-24s %3d %3d %s\n", $1, $2, $3, substr($4, 1, 110) }'
  echo "distinct cited SRS IDs: $(cut -f1 "$W/cites.tsv" | LC_ALL=C sort -u | wc -l | tr -d ' ')"
  exit 0
fi

# ---- 3. gate
FAIL=0
bad() { echo "$1"; FAIL=$((FAIL + 1)); }
[ -f "$REG" ] || { echo "ERROR: register not found: $REG"; exit 2; }
grep -v '^#' "$REG" | grep -vE '^id[[:space:]]' | grep -v '^[[:space:]]*$' > "$W/reg.tsv"
{
  awk -F'\t' 'NF < 4 { print "BADROW line " NR ": fewer than 4 columns: " $0 }' "$W/reg.tsv"
  awk -F'\t' 'NF >= 4 && $3 != "TESTED" && $3 != "DEFERRED" && $3 != "GAP" { print "BADROW " $1 ": status must be TESTED, DEFERRED or GAP, got [" $3 "]" }' "$W/reg.tsv"
  awk -F'\t' 'NF >= 4 && ($3 == "DEFERRED" || $3 == "GAP") && $4 ~ /^[ -]*$/ { print "BADROW " $1 ": " $3 " needs a reason" }' "$W/reg.tsv"
  cut -f1 "$W/reg.tsv" | LC_ALL=C sort | uniq -d | awk '{ print "BADROW duplicate id " $1 }'
} > "$W/bad1.txt"
while IFS= read -r l; do bad "$l"; done < "$W/bad1.txt"

# COUNT: per-section register rows (kind=shall or sr by id shape) vs live counts
awk -F'\t' '{ k = $2 "\t" $1; c[$2]++ } END { for (s in c) print s "\t" c[s] }' "$W/reg.tsv" | LC_ALL=C sort > "$W/regcount.tsv"
awk -F'\t' '{ c[$1]++ } END { for (s in c) print s "\t" c[s] }' "$W/live.tsv" | LC_ALL=C sort > "$W/livecount.tsv"
LC_ALL=C join -t "$(printf '\t')" -a1 -a2 -e 0 -o 0,1.2,2.2 "$W/livecount.tsv" "$W/regcount.tsv" |
  awk -F'\t' '$2 != $3 { print "COUNT section " $1 ": live SRS items=" $2 ", register rows=" $3 }' > "$W/bad2.txt"
while IFS= read -r l; do bad "$l"; done < "$W/bad2.txt"

# ORPHAN / UNCOVERED / STALE
cut -f1 "$W/cites.tsv" | LC_ALL=C sort -u > "$W/cited_ids.txt"
cut -f1 "$W/reg.tsv" | LC_ALL=C sort -u > "$W/reg_ids.txt"
LC_ALL=C comm -23 "$W/cited_ids.txt" "$W/reg_ids.txt" | awk '{ print "ORPHAN cited by tests but not in the register: " $1 }' > "$W/bad3.txt"
while IFS= read -r l; do bad "$l"; done < "$W/bad3.txt"

awk -F'\t' 'NR == FNR { if ($2 == "primary") p[$1]++; else s[$1]++; f[$1] = f[$1] (index(f[$1], $3) ? "" : "<br>" $3); next }
  { id = $1; st = $3; np = p[id] + 0; ns = s[id] + 0
    if (st == "TESTED" && np + ns == 0) res = "UNCOVERED"
    else if (st != "TESTED" && np + ns > 0) res = "STALE"
    else if (st == "DEFERRED") res = "DEFERRED"
    else if (st == "GAP") res = "GAP"
    else if (np > 0) res = "COVERED"
    else res = "COVERED-SECONDARY"
    files = f[id]; sub(/^<br>/, "", files)
    printf "%s\t%s\t%s\t%d\t%d\t%s\t%s\t%s\n", id, $2, res, np, ns, files, $4, $5 }' "$W/cites.tsv" "$W/reg.tsv" |
  LC_ALL=C sort -t "$(printf '\t')" -k2,2V -k1,1V -s > "$W/matrix.tsv"
awk -F'\t' '$3 == "UNCOVERED" { print "UNCOVERED " $1 " (section " $2 "): marked TESTED but no test cites it" } $3 == "STALE" { print "STALE " $1 " (section " $2 "): is not TESTED but " $4 + $5 " citation(s) exist; mark it TESTED" }' "$W/matrix.tsv" > "$W/bad4.txt"
while IFS= read -r l; do bad "$l"; done < "$W/bad4.txt"

N=$(wc -l < "$W/matrix.tsv" | tr -d ' ')
NC=$(awk -F'\t' '$3 == "COVERED"' "$W/matrix.tsv" | wc -l | tr -d ' ')
NS=$(awk -F'\t' '$3 == "COVERED-SECONDARY"' "$W/matrix.tsv" | wc -l | tr -d ' ')
ND=$(awk -F'\t' '$3 == "DEFERRED"' "$W/matrix.tsv" | wc -l | tr -d ' ')
NG=$(awk -F'\t' '$3 == "GAP"' "$W/matrix.tsv" | wc -l | tr -d ' ')
mkdir -p "$(dirname "$OUTM")"
{
  echo "# SRS requirement-to-test traceability matrix"
  echo
  echo "Generated by scripts/gen_traceability.sh from \`$SRS\` and \`$REG\`. Do not edit by hand."
  echo
  echo "Requirements are the \"shall\" bullets of SRS sections 3.1-3.5 and 4.1-4.6 plus the Stimulus/Response pairs of sections 3.2.x.2. The SRS has no IDs; the IDs below are derived (SRS-<section>-<group>-<n>) and recorded in the register. COVERED = a test() name cites the ID; COVERED-SECONDARY = only a test comment cites it; DEFERRED = no test, with the reason from the deferral log; GAP = in scope but no frozen test cites it, listed for a human ruling. DEFERRED and GAP are never counted as covered."
  echo
  echo "| Result | Count |"
  echo "|---|---|"
  echo "| Requirements in register | $N |"
  echo "| COVERED (primary citation) | $NC |"
  echo "| COVERED-SECONDARY | $NS |"
  echo "| DEFERRED (reason from the deferral log) | $ND |"
  echo "| GAP (no citing test; needs a ruling) | $NG |"
  echo "| Gate failures | $FAIL |"
  echo
  echo "| ID | SRS section | Result | Primary | Secondary | Citing test files | Reason or summary |"
  echo "|---|---|---|---|---|---|---|"
  awk -F'\t' '{ printf "| %s | %s | %s | %d | %d | %s | %s |\n", $1, $2, $3, $4, $5, $6, ($3 == "DEFERRED" || $3 == "GAP" ? $7 : $8) }' "$W/matrix.tsv"
  echo
  echo "## Ancillary IDs (not SRS requirements, not gated)"
  echo
  echo "| ID family | Distinct IDs | Meaning |"
  echo "|---|---|---|"
  echo "| REQ-CTRL-<PFX>-nn | $(git grep -ohE 'REQ-CTRL-[A-Z]+-[0-9]+' -- test | LC_ALL=C sort -u | wc -l | tr -d ' ') | controller contract rules (Phase 6) |"
  echo "| CONTRACT-... | $(git grep -ohE 'CONTRACT-[A-Za-z0-9-]+' -- test integration_test | LC_ALL=C sort -u | wc -l | tr -d ' ') | ruling-level behaviour (Phases 5 to 7) |"
} > "$OUTM"

echo "traceability: register rows=$N covered=$NC covered-secondary=$NS deferred=$ND gap=$NG failures=$FAIL"
echo "matrix written to $OUTM"
if [ "$FAIL" -ne 0 ]; then
  echo "TRACEABILITY GATE FAILED: $FAIL problem(s) above"
  exit 1
fi
echo "TRACEABILITY GATE PASSED: every register row is accounted for (covered, deferred with a reason, or listed as a gap), nothing orphaned, counts match the SRS"
exit 0
