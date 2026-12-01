# PACKET 28: System structure and the five critical algorithms (Phase 8, deliverable 5)

### CRITICAL REQUIREMENTS ###
You are an expert technical writer and Dart engineer on Fedora Linux, in a STRICT DOCUMENTATION session.
Follow AGENTS.md. Never run `git add`, `git commit`, `git stash`, `git reset`, `freeze_tests.sh`, `run_verify.sh` or any test run.
Never modify anything under `lib/`, `test/`, `integration_test/`, `packages/`, `scripts/`, `reports/` or `docs/` except creating the one file below.
`lib/src/contract/domain_contract.dart` must never be modified.
You may create ONLY: docs/architecture/system_structure_and_algorithms.md (create the directory if missing).
Never write literal key-like strings, tokens, credential URLs or the words of secret patterns in the file.
### CRITICAL REQUIREMENTS ###

## Truth rules (MANDATORY: describe the code that exists, not the guide)
- Derive every formula, constant, threshold and rule by READING the source. Quote constants as they appear in code. If this packet or any guide disagrees with the code, the code wins; record the difference in the "Deviations" section.
- Every claim about behaviour ends with a source tag in the form `[src: path:Symbol]` and, where a frozen test covers it, `[test: path]`. A claim you cannot tag must be removed or marked "UNVERIFIED".
- Believed facts to VERIFY (do not repeat them unless the code confirms them): FSRS uses a fixed weight vector `_w` with FSRS-4.5-style formulas, the review time is stamped by the caller, and stability 0 means a new card; the FSRS formulas were never verified against the official reference (open issue 3: say so); similarity is normalized Levenshtein with a pass threshold constant (believed 0.80, pass at greater-or-equal) in the speech evaluation model; a module test passes when score is at or above that test's own `passingScore` (DEMO data uses 70; the SRS gives no number); the sync queue has a retry counter only (no dead-letter queue, no backoff, no connectivity detection, no auto-sync; concurrent flush unsupported); auth has no state enum and the app backend is a DEMO in-memory service; Vosk, Whisper and Azure are seams or stubs, never working engines; fill-in-blank content and the module test are DEMO data; progress is per app run (in memory); audio playback is deferred.
- Do not describe the guide's items that the code does not have (dead-letter queue, exponential backoff, Supabase upserts, Azure Edge Function score aggregation, offline tokens) except in the Deviations table as "not implemented".
- See docs/phase7_deferral_log.md for what is deferred; list relevant deferrals instead of implying they exist.

## Required structure of the document
1. Purpose and scope (one paragraph; the app is a language-learning app built MVC with a pure Model).
2. System structure: layers (contract, mvc_framework package, model, controller, view, data/demo, entrypoint composition root), dependency direction, the MVC guard (views never call model mutators), engines only in their own files and the composition root, a component table (component, files, responsibility, key public API) for the six components, and a short data-flow walk of one flashcard review from view to model and back to progress. Use only names that exist in `lib/`.
3. The five critical algorithms, each with: purpose, source file(s), inputs and outputs, the exact rule or formula as implemented (math in plain text or fenced code), numbered pseudocode, worked example with numbers you compute by hand from the code constants, complexity, edge cases and error behaviour, and the frozen tests that cover it:
   3.1 FSRS spaced-repetition scheduling
   3.2 Fill-in-the-blank evaluation (tokenization, slots, distractors, correctness check)
   3.3 Similarity scoring and the pronunciation pass decision
   3.4 Hierarchical completion rules (class, lesson, module, module-test gating)
   3.5 Offline sync queue (enqueue, flush, retry counter) as implemented
4. Deviations from the SRS and from the guide (table: item, expected, actual in code, source tag).
5. Deferred and DEMO-only items (table: item, status, reason, pointer to docs/phase7_deferral_log.md row or `claude/` issue number if given in code comments).
6. Cross-reference list of the four statecharts in reports/uml/statecharts/ (they may not exist yet; list the four expected file names without describing their content).

## Self-check (allowed commands only)
Confirm every `[src: ...]` path exists with `git ls-files`. Confirm `git status --porcelain` lists exactly `?? docs/architecture/` (the new directory) or the one new file.

### CRITICAL REQUIREMENTS ###
Do NOT run git add or git commit. Do NOT touch any file other than the one listed.
Final report, exactly one line, then stop: "ARCH DOC COMPLETE: 1 file written, every source tag resolved, awaiting human review gate."
### CRITICAL REQUIREMENTS ###
