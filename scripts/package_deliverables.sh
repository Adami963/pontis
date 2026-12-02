#!/usr/bin/env bash
# Pontis Phase 8 Step 13: build the nine-deliverable submission archive from the COMMITTED tree.
# Usage: scripts/package_deliverables.sh [--check] [--skip-docs] [--full-verify] [--allow-missing-deck] [--out-dir DIR]
#   --check               list what would be packaged and report problems; builds nothing and creates no files
#   --skip-docs           reuse the existing doc/api instead of running dart doc
#   --full-verify         also run scripts/run_verify.sh (slow); the fast gates always run
#   --allow-missing-deck  no deck under reports/presentation/: write DECK_EXTERNAL.txt instead of failing
#   --out-dir DIR         archive directory, must be outside the repo (default ~/Project_SWE/submission)
# Never runs git add or git commit. Requires a clean tree so the archive equals HEAD.
cd "$(dirname "$0")/.." || exit 2
CHECK=0
SKIPDOCS=0
FULL=0
NODECK=0
OUTDIR="${PONTIS_SUBMISSION_DIR:-$HOME/Project_SWE/submission}"
while [ "$#" -gt 0 ]; do
  case "$1" in
    --check) CHECK=1 ;;
    --skip-docs) SKIPDOCS=1 ;;
    --full-verify) FULL=1 ;;
    --allow-missing-deck) NODECK=1 ;;
    --out-dir)
      shift
      OUTDIR="${1:-}"
      ;;
    *)
      echo "usage: $0 [--check] [--skip-docs] [--full-verify] [--allow-missing-deck] [--out-dir DIR]"
      exit 2
      ;;
  esac
  shift
done
[ -n "$OUTDIR" ] || { echo "ERROR: --out-dir needs a directory"; exit 2; }
FAILS=0
fail() { echo "FAIL: $1"; FAILS=$((FAILS + 1)); }

ROOT=$(pwd -P)
OUTABS=$(realpath -m "$OUTDIR") || exit 2
case "$OUTABS" in "$ROOT" | "$ROOT"/*) fail "output directory $OUTABS is inside the repository" ;; esac

HEAD7=$(git rev-parse --short=7 HEAD) || exit 2
HEADFULL=$(git rev-parse HEAD)
CT=$(git log -1 --format=%ct)
[ -z "$(git status --porcelain)" ] || fail "working tree is not clean; commit or remove changes first"

list_of() {
  case "$1" in
    1) git ls-files -- packets reports/prompt_pack ;;
    2) git ls-files -- integration_test scripts/run_acceptance.sh scripts/benchmarks reports/presentation/screenshots reports/presentation/screenshot_checklist.md ;;
    3) git ls-files -- reports/uml | grep -v '^reports/uml/statecharts/' ;;
    4) git ls-files -- reports/uml/statecharts ;;
    5) git ls-files -- docs reports/traceability_matrix.md reports/git_audit.md reports/consistency_audit.md ;;
    6) git ls-files -- lib packages pubspec.yaml pubspec.lock analysis_options.yaml android ios linux macos windows web scripts AGENTS.md CLAUDE.md README.md .gitignore ;;
    8) git ls-files -- test ;;
    9) git ls-files -- 'reports/presentation/*.pptx' 'reports/presentation/*.pdf' ;;
  esac
}

echo "packaging plan at HEAD $HEAD7:"
for n in 1 2 3 4 5 6 8 9; do
  echo "  deliverable $n: $(list_of "$n" | wc -l | tr -d ' ') files"
done
[ -n "$(git ls-files -- reports/prompt_pack/INDEX.md)" ] || fail "reports/prompt_pack/INDEX.md is not committed (run scripts/gen_prompt_pack_index.sh)"
[ -n "$(git ls-files -- integration_test | head -n 1)" ] || fail "no acceptance tests under integration_test/"
NSHOT=$(git ls-files -- reports/presentation/screenshots | grep -ciE '\.(png|jpg|jpeg)$')
echo "  acceptance screenshots committed: $NSHOT"
[ "$NSHOT" -ge 1 ] || fail "no screenshots committed under reports/presentation/screenshots/"
for n in 1 3 4 5 6 8; do
  [ -n "$(list_of "$n" | head -n 1)" ] || fail "deliverable $n has no tracked files"
done
if [ -z "$(list_of 9 | head -n 1)" ]; then
  if [ "$NODECK" -eq 1 ]; then
    echo "  deliverable 9: no deck committed; DECK_EXTERNAL.txt will be written (--allow-missing-deck)"
  else
    fail "deliverable 9: no .pptx or .pdf under reports/presentation/ (commit the deck, or pass --allow-missing-deck)"
  fi
fi

if [ "$CHECK" -eq 1 ]; then
  if [ "$FAILS" -ne 0 ]; then
    echo "PACKAGE CHECK FAILED: $FAILS problem(s)"
    exit 1
  fi
  echo "PACKAGE CHECK PASSED"
  exit 0
fi
[ "$FAILS" -eq 0 ] || { echo "PACKAGE FAILED before building: $FAILS problem(s)"; exit 1; }
mkdir -p "$OUTABS" || { echo "ERROR: cannot create $OUTABS"; exit 2; }

# ---- gates
echo "== gate: traceability"
bash scripts/gen_traceability.sh > "$OUTABS/gate_traceability.txt" 2>&1 || { tail -n 5 "$OUTABS/gate_traceability.txt"; echo "PACKAGE FAILED: traceability gate"; exit 1; }
[ -z "$(git status --porcelain)" ] || { git status --porcelain; echo "PACKAGE FAILED: the gate rewrote a tracked file; commit the regenerated matrix first"; exit 1; }
echo "== gate: frozen tests"
bash scripts/verify_frozen.sh > "$OUTABS/gate_frozen.txt" 2>&1 || { tail -n 5 "$OUTABS/gate_frozen.txt"; echo "PACKAGE FAILED: frozen-test verification"; exit 1; }
echo "== gate: secrets isolation"
bash scripts/security/check_secrets_isolation.sh > "$OUTABS/gate_secrets.txt" 2>&1 || { tail -n 5 "$OUTABS/gate_secrets.txt"; echo "PACKAGE FAILED: secrets gate"; exit 1; }
if [ "$FULL" -eq 1 ]; then
  echo "== gate: run_verify (slow)"
  bash scripts/run_verify.sh > "$OUTABS/gate_run_verify.txt" 2>&1 || { tail -n 10 "$OUTABS/gate_run_verify.txt"; echo "PACKAGE FAILED: run_verify"; exit 1; }
fi
if [ "$SKIPDOCS" -eq 0 ]; then
  echo "== api documentation (dart doc --validate-links)"
  rm -rf doc/api
  dart doc --validate-links > "$OUTABS/dart_doc.log" 2>&1
  DRC=$?
  NWARN=$(grep -cE '^[[:space:]]*(warning|error):' "$OUTABS/dart_doc.log")
  [ "$DRC" -eq 0 ] || { tail -n 10 "$OUTABS/dart_doc.log"; echo "PACKAGE FAILED: dart doc exit $DRC"; exit 1; }
  [ "$NWARN" -eq 0 ] || { grep -E '^[[:space:]]*(warning|error):' "$OUTABS/dart_doc.log" | head -n 10; echo "PACKAGE FAILED: dart doc reported $NWARN warning/error line(s)"; exit 1; }
fi
[ -f doc/api/index.html ] || { echo "PACKAGE FAILED: doc/api/index.html is missing"; exit 1; }
[ -z "$(git status --porcelain)" ] || { git status --porcelain; echo "PACKAGE FAILED: tree changed while gates ran"; exit 1; }

# ---- stage
STAGE=$(mktemp -d /tmp/pontis_pkg.XXXXXX) || exit 2
trap 'rm -rf "$STAGE"' EXIT
S="$STAGE/pontis_submission"
mkdir -p "$S/prompt_pack" "$S/acceptance_tests" "$S/uml_diagrams" "$S/statecharts" "$S/architecture_docs" "$S/source_code" "$S/api_docs" "$S/unit_tests" "$S/presentation" || exit 2
stage() { # stage <dir> <deliverable number>
  list_of "$2" | tr '\n' '\0' | xargs -0 -r cp --parents -t "$S/$1"
}
stage prompt_pack 1
stage acceptance_tests 2
stage uml_diagrams 3
stage statecharts 4
stage architecture_docs 5
stage source_code 6
stage unit_tests 8
cp -r doc/api/. "$S/api_docs/"
if [ -n "$(list_of 9 | head -n 1)" ]; then
  stage presentation 9
else
  echo "The presentation deck is supplied separately by the team and is not part of this archive." > "$S/presentation/DECK_EXTERNAL.txt"
fi
{
  echo "Pontis final deliverables (CS4398)"
  echo "commit: $HEADFULL"
  echo "commit date: $(git log -1 --format=%cI)"
  echo "branch: $(git rev-parse --abbrev-ref HEAD)"
  echo "tree clean at packaging: yes"
  echo "dart: $(dart --version 2>&1 | head -n 1)"
  echo "files per deliverable:"
  for d in prompt_pack acceptance_tests uml_diagrams statecharts architecture_docs source_code api_docs unit_tests presentation; do
    echo "  $d: $(find "$S/$d" -type f | wc -l | tr -d ' ')"
  done
} > "$S/MANIFEST.txt"
(cd "$S" && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum > "$STAGE/sums.txt") || exit 2
mv "$STAGE/sums.txt" "$S/SHA256SUMS" || exit 2

# ---- archive
ARCH="$OUTABS/Pontis_Final_Deliverables_CS4398_${HEAD7}.tar.gz"
rm -f "$ARCH" "$ARCH.sha256"
tar --sort=name --mtime="@$CT" --owner=0 --group=0 --numeric-owner -cf "$STAGE/a.tar" -C "$STAGE" pontis_submission || { echo "PACKAGE FAILED: tar"; exit 1; }
gzip -n -9 -c "$STAGE/a.tar" > "$ARCH" || { echo "PACKAGE FAILED: gzip"; exit 1; }
(cd "$OUTABS" && sha256sum "$(basename "$ARCH")" > "$(basename "$ARCH").sha256") || exit 2

# ---- verify the archive as a reviewer would
V=$(mktemp -d /tmp/pontis_verify.XXXXXX) || exit 2
tar -xzf "$ARCH" -C "$V" || { echo "PACKAGE FAILED: archive does not extract"; exit 1; }
BAD=0
(cd "$V/pontis_submission" && sha256sum -c SHA256SUMS --quiet) || BAD=$((BAD + 1))
(cd "$OUTABS" && sha256sum -c "$(basename "$ARCH").sha256" > /dev/null) || BAD=$((BAD + 1))
for d in prompt_pack acceptance_tests uml_diagrams statecharts architecture_docs source_code api_docs unit_tests presentation; do
  [ -n "$(find "$V/pontis_submission/$d" -type f | head -n 1)" ] || { echo "PACKAGE FAILED: $d is empty in the archive"; BAD=$((BAD + 1)); }
done
echo "files in archive: $(find "$V/pontis_submission" -type f | wc -l | tr -d ' ')"
rm -rf "$V"
[ "$BAD" -eq 0 ] || { echo "PACKAGE FAILED: archive verification found $BAD problem(s)"; exit 1; }
echo "archive: $ARCH"
echo "size: $(du -h "$ARCH" | cut -f1)"
echo "sha256: $(cut -d' ' -f1 "$ARCH.sha256")"
echo "PACKAGE PASSED"
exit 0
