# PACKET 27: Four statecharts from the code (Phase 8, deliverable 4)

### CRITICAL REQUIREMENTS ###
You are an expert Dart/UML engineer on Fedora Linux, in a STRICT DOCUMENTATION session.
Follow AGENTS.md. Never run `git add`, `git commit`, `git stash`, `git reset`, `freeze_tests.sh`, `run_verify.sh` or any test run.
Never modify anything under `lib/`, `test/`, `integration_test/`, `packages/`, `scripts/` or `docs/`.
`lib/src/contract/domain_contract.dart` must never be modified.
You may create ONLY these 8 new files (nothing else, no other directory):
  reports/uml/statecharts/curriculum_statechart.puml  and  curriculum_statechart.mmd
  reports/uml/statecharts/test_gating_statechart.puml  and  test_gating_statechart.mmd
  reports/uml/statecharts/auth_session_statechart.puml  and  auth_session_statechart.mmd
  reports/uml/statecharts/sync_queue_statechart.puml  and  sync_queue_statechart.mmd
Never write literal key-like strings, tokens, URLs with credentials or the words of secret patterns in any file.
### CRITICAL REQUIREMENTS ###

## Truth rules (MANDATORY: the charts describe the code that exists, not the guide)
- Read the real source first. The code wins over this packet, the SRS and any guide. If this packet disagrees with the code, follow the code and add a `' DEVIATION:` comment line (PlantUML) / `%% DEVIATION:` line (Mermaid) saying what differs.
- Every state and every transition must carry a source comment naming the Dart file and symbol it comes from, for example `' src: lib/src/model/progress/sync_queue_manager.dart SyncQueueManager.flushQueue`. If a state has no symbol in the code, do NOT invent it: derive it from fields and methods and mark it `' DERIVED STATE (no enum in code)`.
- Known divergences to respect (verify each in code; the code wins):
  - Module test pass mark is each test's own `passingScore` (the DEMO test uses 70), never a fixed 80 percent. A score at or above passingScore passes.
  - The sync queue has a retry counter only. There is NO dead-letter queue, NO exponential backoff, NO connectivity detection and NO automatic reconnect or auto-sync; flushing is triggered explicitly. Concurrent flushQueue is unsupported and enqueue has no dedupe. Do not draw any of those.
  - Auth has no state enum. The auth backend in the app is a DEMO in-memory service. There is no offline-session or token-refresh logic. Account deletion = server-side `AccountDeletionService.eraseAccount` plus the separate local purge `AccountPurgeBridge`.
  - The test lock screen reads the lock when built; it does not live-unlock (reopening refreshes).
  - Progress is per app run (in memory). Do not draw persistence.
- Do not draw behaviour that was deferred (see docs/phase7_deferral_log.md). If a deferred feature is relevant, add one `note` saying it is deferred and why, not a state.

## Step 1: Discover (read-only)
Read at least these (find exact paths with `git ls-files lib | grep -i`): the completion rules engine, user progress model (class/lesson/module completion, getTestLock, purge), test scoring model and session, `PrerequisiteNotMetException`, auth session model and controller, `AccountDeletionService`, `AccountPurgeBridge`, sync queue manager and `ProgressSyncService`, and the contract classes `StudyClass`, `Lesson`, `Module`, `Test`, `TestAttempt`, `Session`.

## Step 2: Draw the four charts (PlantUML `.puml` AND Mermaid `.mmd` for each)
1. curriculum: lifecycle of a class, lesson, module (not started, in progress, complete) and how completion rolls up and unlocks the module test, exactly as the rules engine computes it.
2. test_gating: prerequisite evaluation, locked and unlocked test, test session (started, answering, scored, pass, fail, retake), attempt recording, as TestScoringModel and UserProgressModel implement it.
3. auth_session: signed out, signing in, signed in, sign-in failed, signing out, account deletion (server erase then local purge), as AuthSessionModel and the bridges implement it. Mark derived states.
4. sync_queue: empty, items pending, flushing, flush succeeded, flush failed with retry increment, as SyncQueueManager implements it. Include the guard conditions that exist in code and nothing else.
PlantUML: start with `@startuml`, a `title`, `skinparam shadowing false`; end with `@enduml`. Mermaid: `stateDiagram-v2`. Both files of a chart must show the same states and transitions.

## Step 3: Self-check (allowed commands only)
For each `.puml` run `plantuml -checkonly <file>` and fix syntax until exit 0. Confirm no image files were left behind (`git status --porcelain` must list only the 8 new files, all `??`).

### CRITICAL REQUIREMENTS ###
Do NOT run git add or git commit. Do NOT touch any file outside the 8 listed.
Final report, exactly one line, then stop: "STATECHARTS COMPLETE: 8 files written, plantuml -checkonly exit 0, awaiting human review gate."
### CRITICAL REQUIREMENTS ###
