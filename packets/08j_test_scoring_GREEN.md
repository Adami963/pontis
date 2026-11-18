# PACKET 08J-GREEN: Implement TestScoringModel

### CRITICAL REQUIREMENTS ###
You are an expert Dart engineer operating on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to the policies in AGENTS.md.
You may read: this packet, AGENTS.md, test/unit/model/test/test_scoring_model_test.dart, lib/src/contract/domain_contract.dart, and lib/src/model/test/test_scoring_model.dart.
You may modify EXACTLY ONE file: lib/src/model/test/test_scoring_model.dart.
Do NOT modify, create, or delete anything under test/, scripts/, packets/, or any other file under lib/.
Do NOT run git commit, git add, scripts/freeze_tests.sh, or any command that rewrites test/.test_manifest.sha256.
The model must be pure Dart: import only dart:core and package:pontis/src/contract/domain_contract.dart. No package:flutter, no dart:io, dart:html, dart:ui, no networking, no Supabase, no persistence.
Do NOT add behavior the packet does not describe. Do NOT implement prerequisite gating.
ESCALATION RULE: if any test is contradictory, impossible to satisfy, or appears to encode a mistake, do NOT edit the test and do NOT bend the implementation to a guess. Write reports/escalation_<TEST-ID>.md describing the conflict (test name, expected, why it cannot hold), then STOP and report "ESCALATION: awaiting human".
### CRITICAL REQUIREMENTS ###

## Step 1: Behavior to implement (ratified by the human engineer)
Replace every UnimplementedError in lib/src/model/test/test_scoring_model.dart. Keep the public API and constructor exactly as they are:

    TestScoringModel();
    void startTest(Test test, String userId);
    void selectOption(AnswerOption option);
    bool submitCurrentAnswer();
    void nextQuestion();
    TestAttempt finishTest();
    int getScore();
    Question? getCurrentQuestion();
    int getCurrentQuestionIndex();

Private state: the active Test (nullable), the userId, the start time, the current index, the currently selected AnswerOption (nullable), and a Map<int, bool> from question index to whether that submitted answer was correct.

- startTest(test, userId): stores both, sets the start time to DateTime.now() (the ONLY use of DateTime.now() in the file), resets the index to 0, clears the selection, and clears the answers map. Starting again fully resets. Do NOT implement prerequisite gating; add a short comment "OPEN ISSUE: prerequisite gating (PrerequisiteNotMetException) is not implemented; see Phase 5 report." above startTest.
- selectOption(option): stores option as the current selection, replacing any earlier one (single-select; SRS-3.2.4.3-SMC-1).
- submitCurrentAnswer(): if there is no active test, no selection, or no current question, return false and record nothing. Otherwise the answer is correct only if the current question's options contain the selected option AND selected.isCorrect is true. Record the result in the map under the current index (replacing any earlier result for that index) and return it. (SRS-3.2.4.3-ICS-1)
- nextQuestion(): increments the current index by one and clears the selection. Do not clamp.
- getCurrentQuestion(): returns the question at the current index, or null if there is no active test or the index is out of range.
- getCurrentQuestionIndex(): returns the index.
- getScore(): if there is no active test or it has zero questions, return 0. Otherwise return (100 * correctCount / totalQuestions).round() where correctCount is the number of true values in the map and totalQuestions is test.questions.length. Compute with doubles then round() (Dart's round). Unanswered questions count as wrong. (SRS-3.2.4.3-ICS-2)
- finishTest(): throws StateError if there is no active test. Otherwise computes score = getScore(), passed = score >= test.passingScore (SRS-3.2.6.3-HCR-5), and returns TestAttempt(id: '<userId>_<testId>_<startMicros>', testId: test.id, userId: userId, startedAt: the stored start time, score: score, passed: passed). Use the exact TestAttempt constructor in domain_contract.dart. It does not need to clear state.

Add concise dartdoc on each public method stating the rule it implements and its ID. Keep the file under 150 lines.

## Step 2: Verification
Execute, in order:

    flutter analyze
    flutter test test/unit/model/test/test_scoring_model_test.dart
    ./scripts/verify_frozen.sh
    for g in scripts/guards/*.sh; do bash "$g"; done
    ./scripts/run_verify.sh

Mandatory outcome: all 21 tests pass, analyze reports no issues, the frozen check and all four guards pass, and run_verify.sh passes with 106 tests.
If a test fails, fix the implementation only. If it cannot be fixed without changing a test, apply the ESCALATION RULE.

### CRITICAL REQUIREMENTS ###
Do NOT modify any file under test/.
Do NOT run git commit.
Report exactly: "GREEN SUITE COMPLETE: All tests passing. Awaiting human review gate."
### CRITICAL REQUIREMENTS ###
