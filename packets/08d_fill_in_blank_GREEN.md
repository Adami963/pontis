# PACKET 08D-GREEN: Fill-in-the-Blank Evaluation Implementation

### CRITICAL REQUIREMENTS ###
You are an expert Dart software engineer operating on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to the policies in AGENTS.md.
You may read ONLY: test/unit/model/fillinblank/fill_in_blank_evaluation_test.dart, lib/src/contract/domain_contract.dart, the two files you are editing, and (read-only, for the AbstractModel API) packages/mvc_framework/lib/.
You are STRICTLY FORBIDDEN from editing, deleting, renaming, or commenting out ANY file under test/, scripts/, or packets/.
Your edits are restricted solely to these two files:
  lib/src/model/fillinblank/answer_checker.dart
  lib/src/model/fillinblank/fill_in_blank_model.dart
Do NOT touch lib/src/model/progress/completion_rules_engine.dart or any other file.
If a test cannot be satisfied, or appears wrong or contradictory, do NOT touch it. Write an escalation report to reports/escalation_<ID>.md (use the test's ID) and stop for the human.
The task is finished ONLY when ./scripts/run_verify.sh passes with exit code 0.
### CRITICAL REQUIREMENTS ###

## Step 1: Inspect the failing tests
Read test/unit/model/fillinblank/fill_in_blank_evaluation_test.dart (25 tests). Keep class names, constructors, method names, parameter names, and signatures EXACTLY as they are.

## Step 2: Implement lib/src/model/fillinblank/answer_checker.dart
- normalize(input): return input.trim().toLowerCase(). Nothing else (no accent stripping, no inner-whitespace collapsing).
- compare(input, blank): normalize input; return true if it equals the normalized blank.correctAnswer OR equals the normalized form of ANY entry of blank.acceptedAlternatives. Otherwise false.

## Step 3: Implement lib/src/model/fillinblank/fill_in_blank_model.dart
Keep the existing private fields. Replace every `throw UnimplementedError(...)` and remove the leftover stub statements that only exist to avoid unused-field warnings (for example a bare `_answerChecker;`). Behavior:
- loadExercise(exercise): set _exercise, clear _placedTiles, set _availableTiles to an empty list, set _isEvaluated and _isCorrect to false.
- placeTile(tile, slotIndex): if _placedTiles already contains slotIndex, throw SlotOccupiedException (construct it with the constructor declared in domain_contract.dart). Otherwise store the tile at slotIndex. Do NOT validate the range of slotIndex.
- removeTile(slotIndex): remove the entry for slotIndex if present. Do not touch _availableTiles.
- submit(): slotIndex is a zero-based index into _exercise!.sentence.blanks. First check: if ANY index from 0 to blanks.length - 1 has no placed tile, throw IncompleteSentenceException (constructor as declared in the contract) WITHOUT changing _isEvaluated or _isCorrect. Otherwise compute _isCorrect = true only if _answerChecker.compare(placedTile.text, blanks[i]) is true for EVERY i, then set _isEvaluated = true and return _isCorrect. Use only a null assertion (!) on _exercise; add no other handling for an unloaded exercise.
- reset(): clear _placedTiles, set _availableTiles to an empty list, set _isEvaluated and _isCorrect to false. Keep the loaded _exercise.
- isEvaluated(): return _isEvaluated. isCorrect(): return _isCorrect.
- getPlacedTiles(): return Map<int, WordTile>.unmodifiable(_placedTiles).
- getAvailableTiles(): return List<WordTile>.unmodifiable(_availableTiles).
Do NOT generate, shuffle, or populate a word bank. Do NOT call any notify or listener method inherited from AbstractModel. Do NOT add new imports, new public members, or helper classes. Keep the code pure Dart (no package:flutter, dart:io, dart:ui, or dart:math).

## Step 4: Update dartdoc comments (comment-only changes, use /// comments, keep the existing summary lines)
- placeTile: add "[slotIndex] is a zero-based index into the exercise's sentence blanks (not Blank.position)."
- submit: add that tile text is compared to each blank's correct answer or accepted alternatives after trimming and lowercasing.
- AnswerChecker.compare: add the same matching rule.
- Above loadExercise, add: "Open contract issue: FillInBlankExercise carries no word bank tile list or distractors, so no bank is generated here. Resolve before the controller layer is built."

## Step 5: Run the full verification pipeline
Execute:

    ./scripts/run_verify.sh

Confirm: (1) flutter analyze reports 0 issues, (2) verify_frozen.sh passes, (3) all four architectural guards pass, (4) all 45 unit tests pass (4 mvc_framework, 16 completion rules, 25 fill-in-the-blank).

### CRITICAL REQUIREMENTS ###
Do NOT modify any file under test/.
Do NOT run git commit. Do NOT run scripts/freeze_tests.sh.
Pause and notify the human supervisor when the verify script passes. Report which files you changed.
### CRITICAL REQUIREMENTS ###
