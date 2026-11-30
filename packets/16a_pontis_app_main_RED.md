# PACKET 16A-RED: PontisAppMain composition root widget tests

### CRITICAL REQUIREMENTS ###
You are an expert Flutter test engineer on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to AGENTS.md and CLAUDE.md.
Create exactly ONE file: test/widget/pontis_app_main_test.dart. Edit nothing else.
Do NOT modify anything under lib/, packages/, scripts/, packets/, pubspec.yaml, pubspec.lock, or any existing test.
NEVER modify lib/src/contract/domain_contract.dart.
Do NOT run git add, git commit, git stash, git restore, git checkout, freeze_tests.sh, or run_verify.sh.
You may run only: flutter analyze, and flutter test --no-pub test/widget/pontis_app_main_test.dart
Every test MUST FAIL against the current skeleton (PontisAppMain.build throws UnimplementedError).
The requirement IDs below are DERIVED ruling IDs. They do NOT appear in the SRS text. Do NOT grep the SRS for them.
Report: "RED SUITE COMPLETE: Tests written and verified failing. Awaiting human review gate."
### CRITICAL REQUIREMENTS ###

## Context you may READ (read-only)
- lib/src/entrypoint/pontis_app_main.dart (PontisAppConfig, PontisAppWiring, PontisAppMain.build): the API under test.
- lib/src/contract/domain_contract.dart (AuthService, AccountDeletionService and related types for the fake in A9).
- The file declaring AppFlowShell (locate with: grep -rl "class AppFlowShell" lib/) for its public field names.
- The auth view file used by AppFlowShell for the sign-in screen, for its widget Keys only.
- lib/src/data/demo/demo_pronunciation_set.dart (demoPronunciationSet()).
- Public method signatures ONLY of AuthSessionModel and UserProgressModel (getter names). Do not rely on their implementation.
- Existing files in test/widget/ for style only.

## Test rules
- File: test/widget/pontis_app_main_test.dart. One group() with the label 'PontisAppMain composition root'. The group label must NOT contain any test ID.
- Each test name starts with exactly one ID followed by ': ' (e.g. 'CONTRACT-P7-A1: ...'). Exactly 9 tests, IDs A1..A9, each used once.
- Ruling A4: tests use the PontisAppWiring models for GETTER assertions only. NEVER call a model mutator (signIn, signUp, signOut, load, selectLanguage, recordClassProgress, startRecording, etc.) on any wiring model. Any interaction goes through widgets.
- Widget tests: use await tester.pumpWidget(...) and await tester.pump(...). NEVER use pumpAndSettle.
- No pending timers at test end: do not trigger DEMO delays in A1 to A4. Where a test needs the app pumped, pass PontisAppConfig(authDelay: Duration.zero) unless the test says otherwise.
- No network, no real Supabase, no keys, no new dependencies.

## Requirements and tests
| ID | Test |
|---|---|
| CONTRACT-P7-A1 | build() returns a PontisAppWiring; pumping wiring.app shows exactly one MaterialApp whose title is 'Pontis' and exactly one AppFlowShell. |
| CONTRACT-P7-A2 | After pumping the default build, authModel.getCurrentUser() is null and progressModel.getPendingSyncCount() is 0. |
| CONTRACT-P7-A3 | The AppFlowShell found in the tree holds the SAME instances (identical) as wiring.authModel, wiring.onboardingModel and wiring.progressModel (use AppFlowShell's real public field names). |
| CONTRACT-P7-A4 | Two build() calls return wirings whose seven models are pairwise non-identical (authModel, onboardingModel, flashcardModel, fillInBlankModel, speechModel, testModel, progressModel). |
| CONTRACT-P7-A5 | build(PontisAppConfig(denyFirstMicStartAtPhraseIndex: -1)) throws ArgumentError (use throwsArgumentError). |
| CONTRACT-P7-A6 | build(PontisAppConfig(denyFirstMicStartAtPhraseIndex: demoPronunciationSet().length)) throws ArgumentError. |
| CONTRACT-P7-A7 | build(PontisAppConfig(syncFailFirstPushes: -1)) throws ArgumentError. |
| CONTRACT-P7-A8 | build(PontisAppConfig(denyFirstMicStartAtPhraseIndex: null, syncFailFirstPushes: 0)) returns a PontisAppWiring (no throw). |
| CONTRACT-P7-A9 | With a test fake that implements BOTH AuthService and AccountDeletionService, completes immediately and records calls, passed as authService AND deletionService: pump wiring.app, enter an email and password in the sign-in screen through its Keys, tap the sign-in button, pump; the fake recorded a sign-in call with that email. |

## Steps
1. Read the allowed context. Confirm field names and Keys. Do not guess: if a name you need does not exist, stop and write the gap in your report instead of inventing an API.
2. Write the test file to the rules above.
3. Run flutter analyze (must report no issues) and flutter test --no-pub test/widget/pontis_app_main_test.dart.
4. Confirm all 9 tests fail and every failure involves UnimplementedError (the ArgumentError tests fail with "threw UnimplementedError").
5. If any test passes, it is flawed: rewrite it.

### CRITICAL REQUIREMENTS ###
Only test/widget/pontis_app_main_test.dart is created. No other file changes. No git, no freeze, no run_verify.
Report: "RED SUITE COMPLETE: Tests written and verified failing. Awaiting human review gate."
### CRITICAL REQUIREMENTS ###
