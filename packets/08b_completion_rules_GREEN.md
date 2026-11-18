# PACKET 08B-GREEN: Completion Rules Engine Implementation

### CRITICAL REQUIREMENTS ###
You are an expert Dart software engineer operating on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to the policies in AGENTS.md.
You may read ONLY: the failing tests in test/unit/model/progress/completion_rules_engine_test.dart, lib/src/contract/domain_contract.dart, and the file you are editing.
You are STRICTLY FORBIDDEN from editing, deleting, renaming, or commenting out ANY file under test/, scripts/, or packets/.
Your edits are restricted solely to lib/src/model/progress/completion_rules_engine.dart.
If a test cannot be satisfied, or appears wrong or contradictory, do NOT touch it. Write an escalation report to reports/escalation_<SRS-ID>.md and stop for the human.
The task is finished ONLY when ./scripts/run_verify.sh passes with exit code 0.
### CRITICAL REQUIREMENTS ###

## Step 1: Inspect the failing tests
Read test/unit/model/progress/completion_rules_engine_test.dart. It has 16 tests for SRS-3.2.6.3-HCR-1 to HCR-5.

## Step 2: Implement the five methods in lib/src/model/progress/completion_rules_engine.dart
Keep the class name, constructor, method names, parameter names, and signatures EXACTLY as they are. Replace each `throw UnimplementedError(...)` with the minimal implementation:

    isFlashcardClassComplete(ratingsCount, totalCards)         -> ratingsCount >= totalCards
    isFillInBlankClassComplete(submittedCount, totalExercises) -> submittedCount >= totalExercises
    isPronunciationClassComplete(evaluatedCount, totalPhrases) -> evaluatedCount >= totalPhrases
    isLessonComplete(classesComplete)                          -> classesComplete
    isModuleComplete(testPassed)                               -> testPassed

Do NOT add input validation, exceptions, or special handling for zero, negative, or over-total counts. The SRS does not define those cases.
Do NOT add imports. The file must remain pure Dart with no package:flutter, dart:io, or dart:ui.

## Step 3: Update the dartdoc comments (comment-only change)
Keep the existing summary lines and add the following definitions, using /// comments:
- isFlashcardClassComplete: [ratingsCount] is the number of DISTINCT cards that have received at least one rating, not the number of rating events (SRS-3.2.6.3-HCR-1).
- isFillInBlankClassComplete: [submittedCount] is the number of DISTINCT sentence exercises with a submitted answer (SRS-3.2.6.3-HCR-2).
- isPronunciationClassComplete: [evaluatedCount] is the number of phrases passed PLUS the number of phrases skipped (SRS-3.2.6.3-HCR-3).
- isLessonComplete: [classesComplete] is true only if every contained Class is complete (SRS-3.2.6.3-HCR-4).
- isModuleComplete: [testPassed] is true only if the Module Test was successfully completed (SRS-3.2.6.3-HCR-5).
- Add one sentence to the first three: "Behavior for zero totals, negative counts, or counts above the total is not specified by the SRS."

## Step 4: Run the full verification pipeline
Execute:

    ./scripts/run_verify.sh

Confirm:
1. flutter analyze reports 0 issues.
2. verify_frozen.sh passes.
3. All four architectural guards pass.
4. All unit tests pass (20 in total: 16 for this engine plus the existing mvc_framework tests).

### CRITICAL REQUIREMENTS ###
Do NOT modify any file under test/.
Do NOT run git commit. Do NOT run scripts/freeze_tests.sh.
Pause and notify the human supervisor when the verify script passes. Report which files you changed.
### CRITICAL REQUIREMENTS ###
