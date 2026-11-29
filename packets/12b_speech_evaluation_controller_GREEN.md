# PACKET 12B-GREEN: SpeechEvaluationController Implementation

### CRITICAL REQUIREMENTS ###
You are an expert Dart software engineer operating on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to the policies in AGENTS.md.
Edit EXACTLY ONE file: `lib/src/controller/speech_evaluation_controller.dart`.
You are STRICTLY FORBIDDEN from creating, editing or deleting anything under test/, scripts/ or packages/, or any other lib/ file.
Do NOT import package:flutter or dart:ui. Allowed imports: dart:async, package:mvc_framework/mvc_framework.dart,
package:pontis/src/contract/domain_contract.dart, package:pontis/src/model/pronunciation/speech_evaluation_model.dart.
Do NOT change the public API: keep the constructor `SpeechEvaluationController()` and
`void operation(String action, [dynamic parameter])`. Private helpers are allowed.
Do NOT mention concrete speech engines (Vosk, Whisper, Demo) in the file.
Never write a line containing the word "azure" followed later on the same line by "key" (any case).
Requirement IDs are DERIVED and do not appear in the SRS; do NOT grep the SRS for them.
Do NOT run git or scripts/freeze_tests.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Read (read-only)
- The frozen RED suite: `test/unit/controller/speech_evaluation_controller_test.dart` (19 tests, REQ-CTRL-SPE-01..12).
- `lib/src/model/pronunciation/speech_evaluation_model.dart` (C3-1 skeleton signatures).
- `packages/mvc_framework/lib/src/abstract_controller.dart`.

## Step 2: Implement (approved rulings CR1-CR7)
1. CR1: first statement: `final model = getModel();` and if `model is! SpeechEvaluationModel` throw `StateError` (applies to every action, including unknown ones).
2. `switch (action)`:
   - `'load'`: if `parameter is PronunciationExercise` -> `model.loadExercise(parameter)`;
     else if `parameter is List<PronunciationExercise> && parameter.isNotEmpty` -> `model.loadPhraseSet(parameter)` (pass the same list instance);
     else throw `ArgumentError` (no model call).
   - `'startRecording'`: `unawaited(model.startRecording());` (payload ignored).
   - `'stopRecording'`: `unawaited(model.stopRecording());` (payload ignored).
   - `'next'`: `model.nextPhrase();` (payload ignored).
   - `'skip'`: `model.skipPhrase();` (payload ignored).
   - `default`: throw `UnsupportedError('Unknown action: $action')` (real interpolation; NOT UnimplementedError; no model call).
3. CR4/CR5: no try/catch, no `.catchError`, no `await`: exceptions thrown synchronously by the model propagate unchanged.
4. CR6: never call `model.evaluateSpeech`. There is no `'stopAndEvaluate'` alias.
5. Keep dartdoc comments on the class and `operation` citing CR1-CR7.

## Step 3: Verification
Run:
```bash
flutter analyze
flutter test --no-pub test/unit/controller/speech_evaluation_controller_test.dart
./scripts/run_verify.sh
```
Confirm: analyze clean; all 19 controller tests pass; run_verify passes all 6 gates (verify_frozen untampered, 5 guards pass) with 519 tests.

### CRITICAL REQUIREMENTS ###
Do NOT touch test files, scripts or any file other than the controller.
Do NOT run git commit or freeze_tests.sh.
Pause and report: "GREEN CONTROLLER COMPLETE: REQ-CTRL-SPE-01..12 passing (19/19), run_verify 6/6 with 519 tests. Awaiting human review."
### CRITICAL REQUIREMENTS ###
