# PACKET 11A-RED: FillInBlankController Unit Tests

### CRITICAL REQUIREMENTS ###
You are an expert Dart test engineer operating on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to the policies in AGENTS.md.
Create EXACTLY ONE new file: `test/unit/controller/fill_in_blank_controller_test.dart`.
Do NOT create, modify or delete any other file. In particular do NOT touch anything under lib/, scripts/, packages/, or any other file under test/.
Do NOT read or modify `lib/src/controller/fill_in_blank_controller.dart` beyond importing it.
Requirement IDs below are DERIVED and do NOT appear in the SRS text: do NOT grep the SRS for them.
Tests must compile and FAIL against the unimplemented controller stub.
Do NOT run git add, git commit, scripts/freeze_tests.sh or scripts/run_verify.sh.
### CRITICAL REQUIREMENTS ###

## Step 0: Read (read-only)
- `lib/src/contract/domain_contract.dart` (types Blank, Sentence, WordTile, FillInBlankExercise). NEVER modify it.
- `packages/mvc_framework/lib/src/abstract_controller.dart`, `abstract_model.dart`.
- `lib/src/model/fillinblank/fill_in_blank_model.dart` (public API only; do not modify).
- Pattern references (frozen, read-only):
  - `test/unit/controller/flashcard_controller_test.dart`: copy its recording-fake style and its wrong-model-type fixture.
  - `test/unit/model/fillinblank/fill_in_blank_evaluation_test.dart`: construct `AnswerChecker` EXACTLY as this file does.

## Step 1: Controller responsibilities (approved ruling FB8)
`FillInBlankController extends AbstractController`, `operation(String action, [dynamic parameter])`:
- `'load'`: payload `FillInBlankExercise` -> `model.loadExercise(exercise)` (default empty word bank);
  payload record `({FillInBlankExercise exercise, List<WordTile> wordBank})` -> `model.loadExercise(exercise, wordBank: wordBank)` (same list instance). Any other payload -> `ArgumentError`, no model call.
- `'place'`: payload `WordTile` -> `model.placeInFirstEmptySlot(tile)`. Any other payload (including null and int) -> `ArgumentError`, no model call.
- `'remove'`: payload `int` >= 0 -> `model.removeTile(index)`. null, negative, or non-int -> `ArgumentError`, no model call.
- `'submit'` -> `model.submit()`. `'reset'` -> `model.reset()`.
- Unknown action -> `UnsupportedError` that is NOT an `UnimplementedError`, no model call.
- No model injected, or a model that is not a `FillInBlankModel` -> `StateError`.
- Exceptions thrown by the model propagate unchanged.

## Step 2: Trace table
| Test ID | Traces to |
|---|---|
| REQ-CTRL-FIB-01 | SRS-3.2.2.2-SR-1, CONTRACT-FB8 |
| REQ-CTRL-FIB-02 | SRS-3.2.2.2-SR-1, SRS-3.2.2.3-WBG-1, CONTRACT-FB2 |
| REQ-CTRL-FIB-03 | CONTRACT-FB8 |
| REQ-CTRL-FIB-04 | SRS-3.2.2.2-SR-2, SRS-3.2.2.3-TBS-1, CONTRACT-FB3p |
| REQ-CTRL-FIB-05 | CONTRACT-FB8 |
| REQ-CTRL-FIB-06 | SRS-3.2.2.2-SR-3, SRS-3.2.2.3-TDR-1 |
| REQ-CTRL-FIB-07 | CONTRACT-FB8 |
| REQ-CTRL-FIB-08 | SRS-3.2.2.2-SR-4, SRS-3.2.2.3-RE-1 |
| REQ-CTRL-FIB-09 | CONTRACT-FB4 |
| REQ-CTRL-FIB-10 | CONTRACT-FB8 |
| REQ-CTRL-FIB-11 | CONTRACT-FB8 |
| REQ-CTRL-FIB-12 | CONTRACT-FB8 |
Put this table in a comment at the top of the test file.

## Step 3: Fixtures
- Imports: `package:flutter_test/flutter_test.dart`, `package:mvc_framework/mvc_framework.dart` (if needed for the wrong-model fixture), the contract, `package:pontis/src/controller/fill_in_blank_controller.dart`, the model and `answer_checker.dart` by package path. No `package:flutter/material.dart`. No `DateTime.now(`.
- One exercise: `Sentence(text: 'La niña ___ pan', translation: 'The girl eats bread', languageCode: 'es', blanks: [Blank(position: 2, correctAnswer: 'come')])`, `FillInBlankExercise(id: 'fib-ctrl-1', prompt: 'Complete the sentence', hint: 'comer, 3rd person', sentence: ...)`.
- Tiles: `WordTile(id: 't-come', text: 'come')`, `WordTile(id: 't-canta', text: 'canta', isDistractor: true)`; a typed bank `<WordTile>[tCome, tCanta]`.
- `RecordingFillInBlankModel extends FillInBlankModel` (constructor passes an AnswerChecker built as in the evaluation test). It overrides WITHOUT calling super, recording `(String name, Object? arg)` in a public `calls` list:
  - `void loadExercise(FillInBlankExercise exercise, {List<WordTile> wordBank = const <WordTile>[]})` -> name 'loadExercise', arg = `(exercise, wordBank)`
  - `int placeInFirstEmptySlot(WordTile tile)` -> 'placeInFirstEmptySlot', returns 0
  - `void placeTile(WordTile tile, int slotIndex)` -> 'placeTile'
  - `void removeTile(int slotIndex)` -> 'removeTile'
  - `bool submit()` -> 'submit', returns false; if a public field `Object? throwOnSubmit` is non-null, record then throw it
  - `void reset()` -> 'reset'
- A test-local `class _ModelBoom implements Exception {}` for REQ-12.
- `setUp`: new fake, new `FillInBlankController()..setModel(fake)`.

## Step 4: Write EXACTLY these 18 tests, in `group('FillInBlankController', ...)`, names starting with the ID then a colon
1. `REQ-CTRL-FIB-01: load with a FillInBlankExercise calls loadExercise once with that exercise and an empty word bank`
2. `REQ-CTRL-FIB-02: load with (exercise, wordBank) record passes the same exercise and the same wordBank list`
3. `REQ-CTRL-FIB-03: load with null throws ArgumentError and calls nothing`
4. `REQ-CTRL-FIB-03: load with a String throws ArgumentError and calls nothing`
5. `REQ-CTRL-FIB-03: load with a record missing wordBank throws ArgumentError and calls nothing` (payload `(exercise: ex)`)
6. `REQ-CTRL-FIB-04: place with a WordTile calls placeInFirstEmptySlot once with that tile and never placeTile`
7. `REQ-CTRL-FIB-05: place with null throws ArgumentError and calls nothing`
8. `REQ-CTRL-FIB-05: place with an int throws ArgumentError and calls nothing`
9. `REQ-CTRL-FIB-06: remove with 0 calls removeTile(0) once`
10. `REQ-CTRL-FIB-07: remove with -1 throws ArgumentError and calls nothing`
11. `REQ-CTRL-FIB-07: remove with null throws ArgumentError and calls nothing`
12. `REQ-CTRL-FIB-07: remove with a String throws ArgumentError and calls nothing`
13. `REQ-CTRL-FIB-08: submit calls model.submit once`
14. `REQ-CTRL-FIB-09: reset calls model.reset once`
15. `REQ-CTRL-FIB-10: unknown action throws UnsupportedError (not UnimplementedError) and calls nothing` — use `throwsA(allOf(isA<UnsupportedError>(), isNot(isA<UnimplementedError>())))`
16. `REQ-CTRL-FIB-11: operation without a model throws StateError` (fresh controller, no setModel)
17. `REQ-CTRL-FIB-11: operation with a non-FillInBlankModel model throws StateError` (fixture as in the flashcard controller test)
18. `REQ-CTRL-FIB-12: an exception thrown by the model propagates unchanged` (set `throwOnSubmit = _ModelBoom()`, expect `throwsA(isA<_ModelBoom>())`)
Assertions: identity via `same(...)`; exact `calls` contents/length; for ArgumentError cases `expect(fake.calls, isEmpty)` after the throw check. No loops that generate tests.

## Step 5: Verification (only these commands)
```bash
flutter analyze test/unit/controller/fill_in_blank_controller_test.dart
flutter test test/unit/controller/fill_in_blank_controller_test.dart
```
Analyze must report no issues. All 18 tests must FAIL (failure or error) against the stub; zero passing.

### CRITICAL REQUIREMENTS ###
Do NOT modify lib/src/controller/fill_in_blank_controller.dart or any file other than the new test file.
Do NOT run git commit, git add, freeze_tests.sh or run_verify.sh.
Report: "RED CONTROLLER SUITE COMPLETE: 18 tests verified failing (REQ-CTRL-FIB-01..12). Awaiting human gate."
### CRITICAL REQUIREMENTS ###
